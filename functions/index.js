const functions = require('firebase-functions');
const admin = require('firebase-admin');
const { AccessToken } = require('livekit-server-sdk');

admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();

const COLLECTIONS = {
  users: 'users',
  hostProfiles: 'hostProfiles',
  messages: 'messages',
  callSessions: 'callSessions',
  ledger: 'ledger',
  platform: 'platform',
};

async function getPlatformCutPercent() {
  const doc = await db.collection(COLLECTIONS.platform).doc('config').get();
  const data = doc.exists ? doc.data() : null;
  const cut = data && data.platformCutPercent;
  if (typeof cut === 'number') return cut;
  return 0.2;
}

function getLiveKitConfig() {
  const url = process.env.LIVEKIT_URL;
  const apiKey = process.env.LIVEKIT_API_KEY;
  const apiSecret = process.env.LIVEKIT_API_SECRET;
  if (!url || !apiKey || !apiSecret) {
    throw new functions.https.HttpsError('failed-precondition', 'LiveKit config missing');
  }
  return { url, apiKey, apiSecret };
}

function getChatId(callerId, hostId) {
  return `${callerId}_${hostId}`;
}

async function getRatesForHost(hostId) {
  const hostDoc = await db.collection(COLLECTIONS.hostProfiles).doc(hostId).get();
  if (!hostDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Host profile not found');
  }
  const data = hostDoc.data();
  return {
    textRate: Number(data.textRate || 0),
    audioRate: Number(data.audioRate || 0),
    videoRate: Number(data.videoRate || 0),
  };
}

exports.addBalance = functions.https.onCall(async (data, context) => {
  const uid = context.auth && context.auth.uid;
  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }
  const amount = Number(data.amount || 0);
  if (amount <= 0) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid amount');
  }

  const userRef = db.collection(COLLECTIONS.users).doc(uid);
  await db.runTransaction(async (tx) => {
    const userDoc = await tx.get(userRef);
    if (!userDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'User not found');
    }
    const current = Number(userDoc.data().walletBalance || 0);
    tx.update(userRef, { walletBalance: current + amount });
  });

  return { ok: true };
});

exports.updateFcmToken = functions.https.onCall(async (data, context) => {
  const uid = context.auth && context.auth.uid;
  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }
  const token = String(data.token || '').trim();
  if (!token) {
    throw new functions.https.HttpsError('invalid-argument', 'token required');
  }
  await db.collection(COLLECTIONS.users).doc(uid).update({
    fcmToken: token,
    fcmUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { ok: true };
});

exports.sendMessagePaid = functions.https.onCall(async (data, context) => {
  const callerId = context.auth && context.auth.uid;
  if (!callerId) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const hostId = String(data.hostId || '');
  const text = String(data.text || '').trim();
  if (!hostId || !text) {
    throw new functions.https.HttpsError('invalid-argument', 'hostId and text required');
  }

  const platformCutPercent = await getPlatformCutPercent();
  const rates = await getRatesForHost(hostId);
  const amountCharged = rates.textRate;

  if (amountCharged <= 0) {
    throw new functions.https.HttpsError('failed-precondition', 'Text rate not set');
  }

  const callerRef = db.collection(COLLECTIONS.users).doc(callerId);
  const hostRef = db.collection(COLLECTIONS.hostProfiles).doc(hostId);
  const ledgerRef = db.collection(COLLECTIONS.ledger).doc();
  const messageRef = db.collection(COLLECTIONS.messages).doc();

  await db.runTransaction(async (tx) => {
    const callerDoc = await tx.get(callerRef);
    const hostDoc = await tx.get(hostRef);
    if (!callerDoc.exists || !hostDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Caller or host not found');
    }

    const callerBalance = Number(callerDoc.data().walletBalance || 0);
    if (callerBalance < amountCharged) {
      throw new functions.https.HttpsError('failed-precondition', 'Insufficient balance');
    }

    const platformCut = amountCharged * platformCutPercent;
    const hostEarned = amountCharged - platformCut;

    tx.update(callerRef, { walletBalance: callerBalance - amountCharged });
    tx.update(hostRef, { earnings: Number(hostDoc.data().earnings || 0) + hostEarned });

    tx.set(ledgerRef, {
      callerId,
      hostId,
      type: 'text',
      amountCharged,
      platformCut,
      hostEarned,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    tx.set(messageRef, {
      fromId: callerId,
      toId: hostId,
      chatId: getChatId(callerId, hostId),
      text,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { ok: true };
});

exports.startCall = functions.https.onCall(async (data, context) => {
  const callerId = context.auth && context.auth.uid;
  if (!callerId) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const hostId = String(data.hostId || '');
  const type = String(data.type || 'audio');
  if (!hostId || (type !== 'audio' && type !== 'video')) {
    throw new functions.https.HttpsError('invalid-argument', 'hostId and valid type required');
  }

  const rates = await getRatesForHost(hostId);
  const rate = type === 'video' ? rates.videoRate : rates.audioRate;

  if (rate <= 0) {
    throw new functions.https.HttpsError('failed-precondition', 'Rate not set');
  }

  const callerRef = db.collection(COLLECTIONS.users).doc(callerId);
  const callRef = db.collection(COLLECTIONS.callSessions).doc();
  const roomName = callRef.id;

  await db.runTransaction(async (tx) => {
    const callerDoc = await tx.get(callerRef);
    if (!callerDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Caller not found');
    }
    const balance = Number(callerDoc.data().walletBalance || 0);
    if (balance < rate) {
      throw new functions.https.HttpsError('failed-precondition', 'Insufficient balance for 1 minute');
    }
    const estimatedSecondsLeft = Math.floor((balance / rate) * 60);
    tx.set(callRef, {
      callerId,
      hostId,
      type,
      roomName,
      startedAt: admin.firestore.FieldValue.serverTimestamp(),
      isActive: true,
      totalMinutes: 0,
      ratePerMinute: rate,
      estimatedSecondsLeft,
      estimateUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      lowBalanceWarning: estimatedSecondsLeft <= 60,
    });
  });

  return { callId: callRef.id, roomName };
});

exports.endCall = functions.https.onCall(async (data, context) => {
  const uid = context.auth && context.auth.uid;
  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }
  const callId = String(data.callId || '');
  if (!callId) {
    throw new functions.https.HttpsError('invalid-argument', 'callId required');
  }

  const callRef = db.collection(COLLECTIONS.callSessions).doc(callId);
  await callRef.update({
    isActive: false,
    endedBy: uid,
    endedReason: 'manual',
    endedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { ok: true };
});

exports.getLiveKitToken = functions.https.onCall(async (data, context) => {
  const uid = context.auth && context.auth.uid;
  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }
  const roomName = String(data.roomName || '').trim();
  if (!roomName) {
    throw new functions.https.HttpsError('invalid-argument', 'roomName required');
  }

  const callDoc = await db.collection(COLLECTIONS.callSessions).doc(roomName).get();
  if (!callDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Call not found');
  }
  const call = callDoc.data();
  if (call.callerId !== uid && call.hostId !== uid) {
    throw new functions.https.HttpsError('permission-denied', 'Not allowed');
  }

  const { url, apiKey, apiSecret } = getLiveKitConfig();
  const token = new AccessToken(apiKey, apiSecret, {
    identity: uid,
    name: uid,
  });
  token.addGrant({
    roomJoin: true,
    room: roomName,
    canPublish: true,
    canSubscribe: true,
  });

  return { token: token.toJwt(), url };
});

async function notifyHostCallEnded(hostId, callId, reason) {
  const hostUserDoc = await db.collection(COLLECTIONS.users).doc(hostId).get();
  if (!hostUserDoc.exists) return;
  const token = hostUserDoc.data().fcmToken;
  if (!token) return;
  await messaging.send({
    token,
    notification: {
      title: 'Call ended',
      body: reason === 'insufficient_balance' ? 'Caller balance ended the call.' : 'Call ended.',
    },
    data: {
      callId,
      reason,
    },
  });
}

exports.billActiveCalls = functions.pubsub.schedule('every 1 minutes').onRun(async () => {
  const platformCutPercent = await getPlatformCutPercent();
  const activeCallsSnap = await db
    .collection(COLLECTIONS.callSessions)
    .where('isActive', '==', true)
    .get();

  const tasks = activeCallsSnap.docs.map(async (doc) => {
    const call = doc.data();
    const callId = doc.id;
    const callerId = call.callerId;
    const hostId = call.hostId;
    const type = call.type;

    const rates = await getRatesForHost(hostId);
    const rate = type === 'video' ? rates.videoRate : rates.audioRate;
    if (rate <= 0) return;

    const callerRef = db.collection(COLLECTIONS.users).doc(callerId);
    const hostRef = db.collection(COLLECTIONS.hostProfiles).doc(hostId);
    const callRef = db.collection(COLLECTIONS.callSessions).doc(callId);
    const ledgerRef = db.collection(COLLECTIONS.ledger).doc();

    let shouldNotify = false;
    await db.runTransaction(async (tx) => {
      const callerDoc = await tx.get(callerRef);
      const hostDoc = await tx.get(hostRef);
      const callDoc = await tx.get(callRef);

      if (!callerDoc.exists || !hostDoc.exists || !callDoc.exists) return;
      if (!callDoc.data().isActive) return;

      const balance = Number(callerDoc.data().walletBalance || 0);
      if (balance < rate) {
        tx.update(callRef, {
          isActive: false,
          endedAt: admin.firestore.FieldValue.serverTimestamp(),
          endedReason: 'insufficient_balance',
          endedBy: 'system',
          lowBalanceWarning: true,
        });
        shouldNotify = true;
        return;
      }

      const platformCut = rate * platformCutPercent;
      const hostEarned = rate - platformCut;
      const nextBalance = balance - rate;
      const estimatedSecondsLeft = Math.floor((nextBalance / rate) * 60);

      tx.update(callerRef, { walletBalance: balance - rate });
      tx.update(hostRef, { earnings: Number(hostDoc.data().earnings || 0) + hostEarned });
      tx.update(callRef, {
        totalMinutes: Number(callDoc.data().totalMinutes || 0) + 1,
        lowBalanceWarning: estimatedSecondsLeft <= 60,
        estimatedSecondsLeft,
        estimateUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      tx.set(ledgerRef, {
        callerId,
        hostId,
        type,
        amountCharged: rate,
        platformCut,
        hostEarned,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    if (shouldNotify) {
      await notifyHostCallEnded(hostId, callId, 'insufficient_balance');
    }
  });

  await Promise.all(tasks);
  return null;
});
