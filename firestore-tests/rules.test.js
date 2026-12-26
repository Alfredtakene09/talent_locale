import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
} from 'firebase/firestore';
import { deleteObject, getBytes, listAll, ref, uploadBytes } from 'firebase/storage';

setLogLevel('error');

let env;
const as = (uid) => env.authenticatedContext(uid).firestore();
const visitor = () => env.unauthenticatedContext().firestore();
const filesOf = (uid) => env.authenticatedContext(uid).storage();

const profile = (overrides = {}) => ({
  name: 'Awa',
  headline: 'Couturière',
  category: 'Couture et mode',
  province: "N'Djamena",
  city: "N'Djamena",
  bio: 'Tenues sur mesure et retouches.',
  whatsapp: '+23566000000',
  visible: true,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
  ...overrides,
});

const post = (overrides = {}) => ({
  text: 'Nouvelle collection',
  photoPaths: [],
  createdAt: serverTimestamp(),
  ...overrides,
});

const without = (data, ...keys) =>
  Object.fromEntries(Object.entries(data).filter(([key]) => !keys.includes(key)));

const awa = (db) => doc(db, 'profiles/awa');
const save = (data, uid = 'awa') => setDoc(awa(as(uid)), data);
const publish = (data, uid = 'awa') => setDoc(doc(as(uid), 'profiles/awa/posts/p1'), data);

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-talents',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
    storage: { rules: readFileSync('../storage.rules', 'utf8') },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
});
after(() => env.cleanup());

test('fiche complète ou minimale acceptée', async () => {
  await assertSucceeds(
    save(profile({ photoPath: 'profiles/awa/a1.jpg', phone: '+23566000000', email: 'awa@example.com' })),
  );
  await assertSucceeds(updateDoc(awa(as('awa')), { photoPath: deleteField(), updatedAt: serverTimestamp() }));
});

test('fiche invalide refusée', async () => {
  for (const bad of [
    { name: 'A' },
    { headline: '' },
    { category: 'Inconnue' },
    { province: 'Paris' },
    { city: 'x'.repeat(81) },
    { bio: 'court' },
    { visible: 'oui' },
    { whatsapp: '66000000' },
    { email: 'awa' },
    { photoPath: 'https://evil.td/a.jpg' },
    { photoPath: 'profiles/ben/a1.jpg' },
    { createdAt: new Date(0) },
    { admin: true },
  ]) {
    await assertFails(save(profile(bad)));
  }
});

test('au moins un contact obligatoire', async () => {
  await assertFails(save(without(profile(), 'whatsapp')));
  await assertSucceeds(save(profile()));
  await assertFails(updateDoc(awa(as('awa')), { whatsapp: deleteField() }));
});

test("personne n'écrit la fiche d'un autre", async () => {
  await assertFails(save(profile(), 'ben'));
  await save(profile());
  await assertFails(updateDoc(awa(as('ben')), { name: 'Pirate' }));
  await assertFails(deleteDoc(awa(as('ben'))));
  await assertFails(setDoc(awa(visitor()), profile()));
});

test('fiche visible lue sans compte, fiche masquée non', async () => {
  const visible = (db) => getDocs(query(collection(db, 'profiles'), where('visible', '==', true)));
  await save(profile());
  await publish(post());
  await assertSucceeds(getDoc(awa(visitor())));
  await assertSucceeds(visible(visitor()));
  await assertSucceeds(getDocs(collection(visitor(), 'profiles/awa/posts')));
  await assertFails(getDocs(collection(visitor(), 'profiles')));

  await assertSucceeds(updateDoc(awa(as('awa')), { visible: false }));
  await assertFails(getDoc(awa(visitor())));
  await assertFails(getDoc(awa(as('ben'))));
  await assertFails(getDocs(collection(visitor(), 'profiles/awa/posts')));
  await assertSucceeds(getDoc(awa(as('awa'))));
  await assertSucceeds(getDocs(collection(as('awa'), 'profiles/awa/posts')));
});

test('le propriétaire peut constater que sa fiche n\'existe pas', async () => {
  await assertSucceeds(getDoc(awa(as('awa'))));
});

test('date de création non modifiable', async () => {
  await save(profile());
  await assertFails(updateDoc(awa(as('awa')), { createdAt: serverTimestamp() }));
  await assertFails(updateDoc(awa(as('awa')), { updatedAt: new Date(4e12) }));
});

test('activité : auteur, contenu et photos contrôlés', async () => {
  await assertFails(publish(post()));
  await save(profile());
  const photos = (n, uid = 'awa') => Array.from({ length: n }, (_, i) => `profiles/${uid}/a${i}.jpg`);
  await assertFails(publish(post(), 'ben'));
  for (const bad of [
    { text: 'x' },
    { photoPaths: photos(6) },
    { photoPaths: photos(1, 'ben') },
    { photoPaths: [...photos(4), 'https://evil.td/a.jpg'] },
    { createdAt: new Date(0) },
    { likes: 100 },
  ]) {
    await assertFails(publish(post(bad)));
  }
  await assertSucceeds(publish(post({ photoPaths: photos(5), videoUrl: 'https://youtu.be/abc' })));
  await assertFails(updateDoc(doc(as('awa'), 'profiles/awa/posts/p1'), { text: 'Modifié' }));
  await assertFails(deleteDoc(doc(as('ben'), 'profiles/awa/posts/p1')));
  await assertSucceeds(deleteDoc(doc(as('awa'), 'profiles/awa/posts/p1')));
});

test('liens vidéo : sites connus seulement', async () => {
  await save(profile());
  for (const videoUrl of [
    'http://youtube.com/watch?v=abc',
    'https://youtube.com.evil.td/abc',
    'https://youtube.com@evil.td/abc',
    'https://evil.td/youtube.com/abc',
    'javascript:alert(1)',
  ]) {
    await assertFails(publish(post({ videoUrl })));
  }
  for (const [i, videoUrl] of [
    'https://m.youtube.com/shorts/abc',
    'https://vm.tiktok.com/abc/',
    'https://fb.watch/abc/',
    'https://www.instagram.com/reel/abc/',
  ].entries()) {
    await assertSucceeds(setDoc(doc(as('awa'), `profiles/awa/posts/v${i}`), post({ videoUrl })));
  }
});

test('photos : lecture publique, écriture par le propriétaire', async () => {
  const jpeg = { contentType: 'image/jpeg' };
  const bytes = new Uint8Array([1, 2, 3]);
  const path = 'profiles/awa/a1.jpg';
  await assertFails(uploadBytes(ref(filesOf('ben'), path), bytes, jpeg));
  await assertFails(uploadBytes(ref(filesOf('awa'), path), bytes, { contentType: 'text/html' }));
  await assertFails(uploadBytes(ref(filesOf('awa'), path), new Uint8Array(5 * 1024 * 1024 + 1), jpeg));
  await assertSucceeds(uploadBytes(ref(filesOf('awa'), path), bytes, jpeg));
  await assertSucceeds(uploadBytes(ref(filesOf('awa'), path), bytes, jpeg));
  await assertFails(uploadBytes(ref(filesOf('ben'), path), bytes, jpeg));
  const publicFiles = env.unauthenticatedContext().storage();
  await assertSucceeds(getBytes(ref(publicFiles, path)));
  await assertFails(listAll(ref(publicFiles, 'profiles/awa')));
  await assertFails(deleteObject(ref(filesOf('ben'), path)));
  await assertSucceeds(listAll(ref(filesOf('awa'), 'profiles/awa')));
  await assertSucceeds(deleteObject(ref(filesOf('awa'), path)));
});

test('signalement : anonyme, contrôlé et illisible', async () => {
  const report = (overrides = {}) => ({
    profileUid: 'awa',
    reason: 'Arnaque',
    createdAt: serverTimestamp(),
    ...overrides,
  });
  const send = (data) => setDoc(doc(visitor(), 'reports/r1'), data);
  await assertFails(send(report()));
  await save(profile());
  for (const bad of [{ reason: 'Texte libre' }, { createdAt: new Date(0) }, { note: 'x' }]) {
    await assertFails(send(report(bad)));
  }
  await assertSucceeds(send(report()));
  await assertFails(send(report()));
  await assertFails(getDoc(doc(as('awa'), 'reports/r1')));
  await assertFails(getDocs(collection(visitor(), 'reports')));
});

test('tout le reste est fermé', async () => {
  await assertFails(setDoc(doc(as('awa'), 'talents/t1'), { title: 'x' }));
  await assertFails(getDoc(doc(visitor(), 'users/awa')));
});
