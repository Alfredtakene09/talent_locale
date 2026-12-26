import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

setLogLevel('error');

let env;
const as = (uid) => env.authenticatedContext(uid).firestore();
const visitor = () => env.unauthenticatedContext().firestore();

const talent = (overrides = {}) => ({
  userId: 'awa',
  title: 'Cours de guitare',
  description: 'Tous niveaux, à domicile.',
  categories: ['Musique'],
  location: 'Cotonou',
  createdAt: serverTimestamp(),
  isAvailable: true,
  ...overrides,
});

const message = (overrides = {}) => ({
  senderId: 'awa',
  receiverId: 'ben',
  text: 'Bonjour',
  timestamp: serverTimestamp(),
  ...overrides,
});

const room = (overrides = {}) => ({
  participants: ['awa', 'ben'],
  lastMessage: 'Bonjour',
  updatedAt: serverTimestamp(),
  ...overrides,
});

function send(db, roomId, roomData, messageData) {
  const batch = writeBatch(db);
  const ref = doc(db, 'chat_rooms', roomId);
  batch.set(ref, roomData);
  batch.set(doc(collection(ref, 'messages')), messageData);
  return batch.commit();
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-talents',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
  });
});

after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/awa'), { uid: 'awa', username: 'Awa' });
    await setDoc(doc(db, 'talents/t1'), talent());
    await setDoc(doc(db, 'chat_rooms/awa_ben'), room());
    await setDoc(doc(db, 'chat_rooms/awa_ben/messages/m1'), message());
  });
});

test('users : fiche publique, liste interdite', async () => {
  await assertSucceeds(getDoc(doc(visitor(), 'users/awa')));
  await assertFails(getDocs(collection(visitor(), 'users')));
  await assertFails(getDocs(collection(as('ben'), 'users')));
});

test('users : chacun écrit seulement sa fiche, sans e-mail', async () => {
  const ben = { uid: 'ben', username: 'Ben' };
  await assertSucceeds(setDoc(doc(as('ben'), 'users/ben'), ben));
  await assertFails(setDoc(doc(as('awa'), 'users/ben'), ben));
  await assertFails(setDoc(doc(visitor(), 'users/ben'), ben));
  await assertFails(
    setDoc(doc(as('ben'), 'users/ben'), { ...ben, email: 'b@example.com' }),
  );
  await assertFails(
    setDoc(doc(as('ben'), 'users/ben'), { ...ben, username: 'B' }),
  );
  await assertFails(setDoc(doc(as('ben'), 'users/ben'), { ...ben, uid: 'awa' }));
});

test('talents : lecture publique', async () => {
  await assertSucceeds(
    getDocs(query(collection(visitor(), 'talents'), orderBy('createdAt', 'desc'))),
  );
});

test('talents : publication contrôlée', async () => {
  const publish = (db, data) => setDoc(doc(db, 'talents/new'), data);
  await assertFails(publish(visitor(), talent()));
  await assertFails(publish(as('awa'), talent({ userId: 'ben' })));
  await assertFails(publish(as('awa'), talent({ title: 'ab' })));
  await assertFails(publish(as('awa'), talent({ title: 'a'.repeat(81) })));
  await assertFails(publish(as('awa'), talent({ description: 'court' })));
  await assertFails(publish(as('awa'), talent({ location: 'x' })));
  await assertFails(publish(as('awa'), talent({ categories: [] })));
  await assertFails(publish(as('awa'), talent({ categories: ['Danse', 'Design'] })));
  await assertFails(publish(as('awa'), talent({ categories: ['Tous'] })));
  await assertFails(publish(as('awa'), talent({ categories: [3] })));
  await assertFails(publish(as('awa'), talent({ rating: 5 })));
  await assertFails(publish(as('awa'), talent({ isAvailable: 'oui' })));
  await assertFails(
    publish(as('awa'), talent({ createdAt: Timestamp.fromDate(new Date(2030, 1, 1)) })),
  );
  await assertSucceeds(publish(as('awa'), talent()));
});

test('talents : seul l\'auteur supprime, personne ne modifie', async () => {
  await assertFails(deleteDoc(doc(as('ben'), 'talents/t1')));
  await assertFails(deleteDoc(doc(visitor(), 'talents/t1')));
  await assertFails(updateDoc(doc(as('awa'), 'talents/t1'), { title: 'Autre titre' }));
  await assertSucceeds(deleteDoc(doc(as('awa'), 'talents/t1')));
});

test('chat : seuls les participants lisent', async () => {
  for (const uid of ['awa', 'ben']) {
    await assertSucceeds(getDoc(doc(as(uid), 'chat_rooms/awa_ben')));
    await assertSucceeds(getDocs(collection(as(uid), 'chat_rooms/awa_ben/messages')));
    await assertSucceeds(
      getDocs(
        query(collection(as(uid), 'chat_rooms'), where('participants', 'array-contains', uid)),
      ),
    );
  }
  for (const db of [as('chloe'), visitor()]) {
    await assertFails(getDoc(doc(db, 'chat_rooms/awa_ben')));
    await assertFails(getDocs(collection(db, 'chat_rooms/awa_ben/messages')));
    await assertFails(getDocs(collection(db, 'chat_rooms')));
  }
});

test('chat : ouvrir une conversation qui n\'existe pas encore', async () => {
  await assertSucceeds(getDocs(collection(as('chloe'), 'chat_rooms/awa_chloe/messages')));
});

test('chat : envoyer', async () => {
  await assertSucceeds(send(as('awa'), 'awa_ben', room(), message()));
  await assertSucceeds(
    send(as('ben'), 'awa_ben', room(), message({ senderId: 'ben', receiverId: 'awa' })),
  );
  await assertSucceeds(
    send(
      as('chloe'),
      'awa_chloe',
      room({ participants: ['awa', 'chloe'] }),
      message({ senderId: 'chloe', receiverId: 'awa' }),
    ),
  );
});

test('chat : envois refusés', async () => {
  await assertFails(send(as('chloe'), 'awa_ben', room(), message({ senderId: 'chloe' })));
  await assertFails(send(as('awa'), 'awa_ben', room({ participants: ['awa', 'chloe'] }), message()));
  await assertFails(send(as('awa'), 'awa_ben', room({ extra: 1 }), message()));
  const send1 = (overrides) => send(as('awa'), 'awa_ben', room(), message(overrides));
  await assertFails(send1({ senderId: 'ben', receiverId: 'awa' }));
  await assertFails(send1({ receiverId: 'chloe' }));
  await assertFails(send1({ receiverId: 'awa' }));
  await assertFails(send1({ text: '' }));
  await assertFails(send1({ text: 'a'.repeat(2001) }));
  await assertFails(send1({ timestamp: Timestamp.fromDate(new Date(2030, 1, 1)) }));
  await assertFails(
    send(as('awa'), 'awa', room({ participants: ['awa'] }), message({ receiverId: 'awa' })),
  );
});

test('chat : identifiant inversé refusé', async () => {
  await assertFails(
    send(as('awa'), 'ben_awa', room({ participants: ['ben', 'awa'] }), message()),
  );
});

test('chat : un message ne change plus', async () => {
  const ref = doc(as('awa'), 'chat_rooms/awa_ben/messages/m1');
  await assertFails(updateDoc(ref, { text: 'Autre' }));
  await assertFails(deleteDoc(ref));
  await assertFails(deleteDoc(doc(as('awa'), 'chat_rooms/awa_ben')));
});
