import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Bytes,
  collection,
  collectionGroup,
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
  writeBatch,
} from 'firebase/firestore';

setLogLevel('error');

let env;
const as = (uid) => env.authenticatedContext(uid).firestore();
const visitor = () => env.unauthenticatedContext().firestore();

const profile = (overrides = {}) => ({
  name: 'Awa',
  headline: 'Couturière',
  category: 'Couture et mode',
  country: 'TD',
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
  });
});
beforeEach(async () => {
  await env.clearFirestore();
});
after(() => env.cleanup());

test('fiche complète ou minimale acceptée', async () => {
  await assertSucceeds(
    save(profile({ photoPath: 'profiles/awa/photos/a1', phone: '+23566000000', email: 'awa@example.com' })),
  );
  await assertSucceeds(updateDoc(awa(as('awa')), { photoPath: deleteField(), updatedAt: serverTimestamp() }));
});

test('fiche invalide refusée', async () => {
  for (const bad of [
    { name: 'A' },
    { headline: '' },
    { category: 'Inconnue' },
    { province: 'Paris' },
    { country: 'FR', province: 'P' },
    { country: 'France' },
    { country: 33 },
    { city: 'x'.repeat(81) },
    { bio: 'court' },
    { visible: 'oui' },
    { whatsapp: '66000000' },
    { email: 'awa' },
    { photoPath: 'https://evil.td/a.jpg' },
    { photoPath: 'profiles/ben/photos/a1' },
    { createdAt: new Date(0) },
    { admin: true },
  ]) {
    await assertFails(save(profile(bad)));
  }
});

test('fiche hors du Tchad, et ancienne app sans pays', async () => {
  await assertSucceeds(save(profile({ country: 'FR', province: 'Île-de-France', city: 'Paris' })));
  await assertSucceeds(deleteDoc(awa(as('awa'))));
  await assertSucceeds(save(without(profile(), 'country')));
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
  const photos = (n, uid = 'awa') => Array.from({ length: n }, (_, i) => `profiles/${uid}/photos/a${i}`);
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
  const photo = (size, overrides = {}) => ({
    bytes: Bytes.fromUint8Array(new Uint8Array(size)),
    createdAt: serverTimestamp(),
    ...overrides,
  });
  const path = 'profiles/awa/photos/a1';
  const send = (db, data) => setDoc(doc(db, path), data);
  await assertFails(send(as('ben'), photo(3)));
  await assertFails(send(visitor(), photo(3)));
  for (const bad of [
    photo(700 * 1024 + 1),
    photo(0),
    photo(3, { bytes: 'texte' }),
    photo(3, { createdAt: new Date(0) }),
    photo(3, { note: 'x' }),
  ]) {
    await assertFails(send(as('awa'), bad));
  }
  await assertSucceeds(send(as('awa'), photo(700 * 1024)));
  // Une nouvelle tentative renvoie la même photo au même endroit.
  await assertSucceeds(send(as('awa'), photo(3)));
  await assertFails(send(as('ben'), photo(3)));
  await assertSucceeds(getDoc(doc(visitor(), path)));
  await assertFails(getDocs(collection(visitor(), 'profiles/awa/photos')));
  await assertFails(deleteDoc(doc(as('ben'), path)));
  await assertSucceeds(getDocs(collection(as('awa'), 'profiles/awa/photos')));
  await assertSucceeds(deleteDoc(doc(as('awa'), path)));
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
  await assertFails(send(report({ reviewUid: 5 })));
  await assertSucceeds(setDoc(doc(visitor(), 'reports/r2'), report({ reviewUid: 'ben' })));
  await assertSucceeds(send(report()));
  await assertFails(send(report()));
  await assertFails(getDoc(doc(as('awa'), 'reports/r1')));
  await assertFails(getDocs(collection(visitor(), 'reports')));
});

const google = (uid) =>
  env.authenticatedContext(uid, { firebase: { sign_in_provider: 'google.com', identities: { 'google.com': ['1'] } } }).firestore();
const review = (uid, overrides = {}) => ({
  authorUid: uid,
  authorName: 'Ben',
  rating: 4,
  text: 'Travail soigné',
  updatedAt: serverTimestamp(),
  ...overrides,
});
const reviewOf = (db, uid) => doc(db, 'profiles/awa/reviews', uid);
/** L'avis et le total de la fiche, ensemble. */
const rate = (db, uid, data, ratingCount, ratingSum) => {
  const batch = writeBatch(db);
  if (data) batch.set(reviewOf(db, uid), data);
  else batch.delete(reviewOf(db, uid));
  batch.update(awa(db), { ratingCount, ratingSum });
  return batch.commit();
};

test('avis : compte Google, un seul par personne, jamais sur soi', async () => {
  await save(profile());
  await assertFails(rate(as('ben'), 'ben', review('ben'), 1, 4));
  await assertFails(rate(visitor(), 'ben', review('ben'), 1, 4));
  await assertFails(rate(google('awa'), 'awa', review('awa'), 1, 4));
  await assertFails(rate(google('ben'), 'zoe', review('zoe'), 1, 4));
  await assertFails(rate(google('ben'), 'ben', review('zoe'), 1, 4));
  for (const bad of [
    { rating: 0 },
    { rating: 6 },
    { rating: 4.5 },
    { rating: '4' },
    { text: 'x'.repeat(501) },
    { authorName: '' },
    { updatedAt: new Date(0) },
    { likes: 1 },
  ]) {
    await assertFails(rate(google('ben'), 'ben', review('ben', bad), 1, bad.rating ?? 4));
  }
  await assertSucceeds(rate(google('ben'), 'ben', review('ben'), 1, 4));
  await assertSucceeds(getDocs(collection(visitor(), 'profiles/awa/reviews')));
});

test('avis : le total suit toujours les avis', async () => {
  await save(profile());
  const ben = google('ben');
  await assertFails(setDoc(reviewOf(ben, 'ben'), review('ben')));
  await assertFails(updateDoc(awa(ben), { ratingCount: 1, ratingSum: 5 }));
  await assertFails(rate(ben, 'ben', review('ben'), 1, 5));
  await assertFails(rate(ben, 'ben', review('ben'), 2, 4));
  await assertSucceeds(rate(ben, 'ben', review('ben'), 1, 4));
  await assertSucceeds(rate(google('zoe'), 'zoe', review('zoe', { rating: 5 }), 2, 9));
  // Modifier, puis retirer son avis.
  await assertFails(rate(ben, 'ben', review('ben', { rating: 1 }), 3, 10));
  await assertSucceeds(rate(ben, 'ben', review('ben', { rating: 1 }), 2, 6));
  await assertFails(deleteDoc(reviewOf(ben, 'ben')));
  await assertFails(rate(google('zoe'), 'ben', null, 1, 5));
  await assertSucceeds(rate(ben, 'ben', null, 1, 5));
});

test("avis : le talent ne peut ni les effacer ni changer sa note", async () => {
  await assertFails(save(profile({ ratingCount: 9, ratingSum: 45 })));
  await save(profile());
  await rate(google('ben'), 'ben', review('ben', { rating: 1 }), 1, 1);
  await assertFails(updateDoc(awa(as('awa')), { ratingSum: 5 }));
  await assertFails(updateDoc(awa(as('awa')), { ratingCount: deleteField(), ratingSum: deleteField() }));
  await assertFails(deleteDoc(reviewOf(as('awa'), 'ben')));
  await assertFails(rate(as('awa'), 'ben', null, 0, 0));
  await assertSucceeds(updateDoc(awa(as('awa')), { name: 'Awa M.', updatedAt: serverTimestamp() }));
  // Compte supprimé : la fiche d'abord, puis ses avis.
  await assertSucceeds(deleteDoc(awa(as('awa'))));
  await assertSucceeds(getDocs(collection(as('awa'), 'profiles/awa/reviews')));
  await assertSucceeds(deleteDoc(reviewOf(as('awa'), 'ben')));
});

test("avis : son auteur l'efface même si la fiche a disparu", async () => {
  await save(profile());
  await rate(google('ben'), 'ben', review('ben'), 1, 4);
  await deleteDoc(awa(as('awa')));
  await assertFails(deleteDoc(reviewOf(google('zoe'), 'ben')));
  await assertSucceeds(deleteDoc(reviewOf(google('ben'), 'ben')));
});

test('avis : fiche masquée, et retrouver ses propres avis', async () => {
  await save(profile());
  await rate(google('ben'), 'ben', review('ben'), 1, 4);
  await updateDoc(awa(as('awa')), { visible: false });
  await assertFails(getDocs(collection(visitor(), 'profiles/awa/reviews')));
  await assertFails(rate(google('zoe'), 'zoe', review('zoe'), 2, 8));
  const by = (db, uid) => getDocs(query(collectionGroup(db, 'reviews'), where('authorUid', '==', uid)));
  await assertSucceeds(by(google('ben'), 'ben'));
  await assertFails(by(google('zoe'), 'ben'));
  await assertSucceeds(rate(google('ben'), 'ben', null, 0, 0));
});

test('tout le reste est fermé', async () => {
  await assertFails(setDoc(doc(as('awa'), 'talents/t1'), { title: 'x' }));
  await assertFails(getDoc(doc(visitor(), 'users/awa')));
});
