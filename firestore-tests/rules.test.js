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
  increment,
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
const as = (uid) => env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();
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
/** Ajoute ou retire un contenu avec son compteur, comme l'app. */
const counted = (db, kind, id, data, uid = 'awa') => {
  const batch = writeBatch(db);
  const ref = doc(db, 'profiles', uid, kind, id);
  if (data) batch.set(ref, data);
  else batch.delete(ref);
  batch.set(doc(db, 'accounts', uid), { [kind]: increment(data ? 1 : -1), last: `${kind}/${id}` }, { merge: true });
  return batch.commit();
};
const publish = (data, uid = 'awa', id = 'p1') => counted(as(uid), 'posts', id, data);
const accept = (db, uid) => setDoc(doc(db, 'accounts', uid), { terms: 1, termsAt: serverTimestamp() }, { merge: true });
/** Le talent supprime sa fiche en fermant son compte. */
const close = (db, uid = 'awa') => {
  const batch = writeBatch(db);
  batch.set(doc(db, 'accounts', uid), { closed: true }, { merge: true });
  batch.delete(doc(db, 'profiles', uid));
  return batch.commit();
};
const admin = () =>
  env
    .authenticatedContext('chef', {
      email: 'fredev.cd@gmail.com',
      email_verified: true,
      firebase: { sign_in_provider: 'google.com', identities: { 'google.com': ['9'] } },
    })
    .firestore();
const sanction = (status, uid = 'awa') =>
  setDoc(doc(admin(), 'moderation', uid), {
    status,
    reason: 'Arnaque',
    note: '',
    name: 'Awa',
    wasVisible: true,
    at: serverTimestamp(),
  });

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-talents',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  for (const uid of ['awa', 'ben', 'zoe']) await accept(as(uid), uid);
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
});

test('ancienne fiche sans pays', async () => {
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
    await assertSucceeds(publish(post({ videoUrl }), 'awa', `v${i}`));
  }
});

test('photos : lecture publique, écriture par le propriétaire', async () => {
  const photo = (size, overrides = {}) => ({
    bytes: Bytes.fromUint8Array(new Uint8Array(size)),
    createdAt: serverTimestamp(),
    ...overrides,
  });
  const path = 'profiles/awa/photos/a1';
  const send = (db, data) => counted(db, 'photos', 'a1', data);
  await assertFails(send(as('awa'), photo(3)));
  await save(profile());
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
  await assertSucceeds(setDoc(doc(as('awa'), path), photo(3)));
  await assertFails(send(as('ben'), photo(3)));
  await assertSucceeds(getDoc(doc(visitor(), path)));
  await updateDoc(awa(as('awa')), { visible: false });
  await assertFails(getDoc(doc(visitor(), path)));
  await assertFails(getDocs(collection(visitor(), 'profiles/awa/photos')));
  await assertFails(deleteDoc(doc(as('ben'), path)));
  await assertSucceeds(getDocs(collection(as('awa'), 'profiles/awa/photos')));
  await assertSucceeds(counted(as('awa'), 'photos', 'a1', null));
});

test('signalement : connecté, un par contenu, lu par la seule administration', async () => {
  const report = (overrides = {}) => ({
    profileUid: 'awa',
    reason: 'Arnaque',
    reporterUid: 'ben',
    createdAt: serverTimestamp(),
    ...overrides,
  });
  const send = (data, id = 'ben_awa', db = as('ben')) => setDoc(doc(db, 'reports', id), data);
  await assertFails(send(report()));
  await save(profile());
  await assertFails(send(report(), 'ben_awa', visitor()));
  await assertFails(send(report(), 'autre'));
  await assertFails(send(report({ reporterUid: 'zoe' }), 'zoe_awa'));
  for (const bad of [{ reason: 'Texte libre' }, { createdAt: new Date(0) }, { note: 'x' }]) {
    await assertFails(send(report(bad)));
  }
  await assertFails(send(report({ reviewUid: 'zoe' }), 'ben_awa_zoe'));
  await rate(google('zoe'), 'zoe', review('zoe'), 1, 4);
  await assertSucceeds(send(report({ reviewUid: 'zoe' }), 'ben_awa_zoe'));
  await assertSucceeds(send(report()));
  await assertSucceeds(send(report()));
  await assertFails(getDoc(doc(as('ben'), 'reports/ben_awa')));
  await assertFails(getDocs(collection(as('awa'), 'reports')));
  await assertFails(deleteDoc(doc(as('awa'), 'reports/ben_awa')));
  await assertSucceeds(getDocs(collection(admin(), 'reports')));
  await assertSucceeds(deleteDoc(doc(admin(), 'reports/ben_awa')));
});

const google = (uid) =>
  env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true, firebase: { sign_in_provider: 'google.com', identities: { 'google.com': ['1'] } } }).firestore();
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
  await assertFails(deleteDoc(awa(as('awa'))));
  await assertSucceeds(close(as('awa')));
  await assertSucceeds(getDocs(collection(as('awa'), 'profiles/awa/reviews')));
  await assertSucceeds(deleteDoc(reviewOf(as('awa'), 'ben')));
  // Recréer la fiche avec le même compte effacerait ses mauvais avis.
  await accept(as('awa'), 'awa');
  await assertFails(save(profile()));
});

test("avis : son auteur l'efface même si la fiche a disparu", async () => {
  await save(profile());
  await rate(google('ben'), 'ben', review('ben'), 1, 4);
  await close(as('awa'));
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

test('publier exige une adresse confirmée et les règles acceptées', async () => {
  const unverified = env.authenticatedContext('awa', { email: 'awa@example.com', email_verified: false }).firestore();
  await assertFails(setDoc(awa(unverified), profile()));
  await assertFails(setDoc(doc(as('neuf'), 'profiles/neuf'), profile()));
  await assertFails(setDoc(doc(as('neuf'), 'accounts/neuf'), { terms: 1, termsAt: serverTimestamp(), photos: -100 }));
  await assertFails(accept(as('ben'), 'neuf'));
  await assertSucceeds(accept(as('neuf'), 'neuf'));
  await assertSucceeds(setDoc(doc(as('neuf'), 'profiles/neuf'), profile()));
  await assertFails(getDoc(doc(as('ben'), 'accounts/neuf')));
});

test('contenus limités à 40, sans tricher sur le compteur', async () => {
  await save(profile());
  const db = as('awa');
  const account = doc(db, 'accounts/awa');
  await assertFails(setDoc(doc(db, 'profiles/awa/posts/p1'), post()));
  await assertFails(updateDoc(account, { posts: -5, last: 'posts/p1' }));
  await assertFails(updateDoc(account, { posts: 0, photos: -9, last: 'posts/p1' }));
  await assertSucceeds(publish(post()));
  // Deux ajouts pour un seul compté.
  const two = writeBatch(db);
  two.set(doc(db, 'profiles/awa/posts/p2'), post());
  two.set(doc(db, 'profiles/awa/posts/p3'), post());
  two.set(account, { posts: increment(1), last: 'posts/p2' }, { merge: true });
  await assertFails(two.commit());
  // Remettre le dernier contenu effacé, sans le compter.
  await assertSucceeds(publish(null));
  await assertFails(setDoc(doc(db, 'profiles/awa/posts/p1'), post()));
  // Retirer du compteur un contenu toujours là.
  await assertSucceeds(publish(post()));
  await assertFails(updateDoc(account, { posts: 0, last: 'posts/p1' }));
  await assertFails(deleteDoc(account));
  await env.withSecurityRulesDisabled((c) => updateDoc(doc(c.firestore(), 'accounts/awa'), { posts: 39 }));
  await assertSucceeds(publish(post(), 'awa', 'p40'));
  await assertFails(publish(post(), 'awa', 'p41'));
});

test('contenu d\'avant les compteurs : effaçable', async () => {
  await save(profile());
  await env.withSecurityRulesDisabled((c) => setDoc(doc(c.firestore(), 'profiles/awa/posts/vieux'), post()));
  const db = as('awa');
  const batch = writeBatch(db);
  batch.delete(doc(db, 'profiles/awa/posts/vieux'));
  batch.set(doc(db, 'accounts/awa'), { posts: 0, last: 'posts/vieux' }, { merge: true });
  await assertSucceeds(batch.commit());
});

test('sanctions : masquée ou bannie, une fiche ne revient pas seule', async () => {
  await save(profile());
  await rate(google('ben'), 'ben', review('ben'), 1, 4);
  await assertSucceeds(sanction('warned'));
  await assertSucceeds(updateDoc(awa(as('awa')), { name: 'Awa M.' }));

  await assertSucceeds(sanction('hidden'));
  await assertSucceeds(updateDoc(awa(admin()), { visible: false }));
  await assertFails(updateDoc(awa(as('awa')), { visible: true }));
  await assertSucceeds(updateDoc(awa(as('awa')), { name: 'Awa corrigée' }));
  await assertSucceeds(getDoc(doc(as('awa'), 'moderation/awa')));
  await assertFails(getDoc(doc(as('ben'), 'moderation/awa')));
  await assertFails(deleteDoc(doc(as('awa'), 'moderation/awa')));

  await assertSucceeds(sanction('banned'));
  await assertFails(updateDoc(awa(as('awa')), { name: 'Retour' }));
  await assertFails(publish(post()));
  await assertFails(
    setDoc(doc(as('awa'), 'reports/awa_awa'), { profileUid: 'awa', reason: 'Arnaque', reporterUid: 'awa', createdAt: serverTimestamp() }),
  );
  // Effacer ses données reste un droit, mais ne lève pas la sanction.
  await assertSucceeds(close(as('awa')));
  await assertFails(save(profile()));
});

test('un banni ne donne plus d\'avis', async () => {
  await save(profile());
  await sanction('banned', 'ben');
  await assertFails(rate(google('ben'), 'ben', review('ben'), 1, 4));
});

test("administration : pouvoirs limités, refusés à qui usurpe l'adresse", async () => {
  await save(profile());
  await publish(post());
  await rate(google('ben'), 'ben', review('ben', { rating: 1 }), 1, 1);
  await updateDoc(awa(as('awa')), { visible: false });
  const fakes = [
    { email: 'fredev.cd@gmail.com', email_verified: false, firebase: { sign_in_provider: 'google.com', identities: {} } },
    { email: 'fredev.cd@gmail.com', email_verified: true, firebase: { sign_in_provider: 'password', identities: {} } },
    { email: 'autre@gmail.com', email_verified: true, firebase: { sign_in_provider: 'google.com', identities: {} } },
  ];
  for (const token of fakes) {
    const db = env.authenticatedContext('faux', token).firestore();
    await assertFails(getDocs(collection(db, 'reports')));
    await assertFails(getDoc(awa(db)));
    await assertFails(updateDoc(awa(db), { category: 'Musique' }));
    await assertFails(setDoc(doc(db, 'moderation/awa'), { status: 'banned' }));
  }
  const db = admin();
  await assertSucceeds(getDocs(collection(db, 'profiles')));
  await assertSucceeds(updateDoc(awa(db), { category: 'Musique', country: 'FR', province: 'Bretagne' }));
  await assertFails(updateDoc(awa(db), { bio: 'Écrit par un autre.' }));
  await assertFails(updateDoc(awa(db), { category: 'Inconnue' }));
  await assertSucceeds(rate(db, 'ben', null, 0, 0));
  await assertSucceeds(counted(db, 'posts', 'p1', null));
  await assertSucceeds(deleteDoc(awa(db)));

  const entry = { uid: 'awa', name: 'Awa', action: 'ban', reason: 'Arnaque', note: '', by: 'chef', at: serverTimestamp() };
  await assertSucceeds(setDoc(doc(db, 'moderation_log/e1'), entry));
  await assertFails(setDoc(doc(db, 'moderation_log/e1'), { ...entry, action: 'warn' }));
  await assertFails(deleteDoc(doc(db, 'moderation_log/e1')));
  await assertFails(getDoc(doc(as('awa'), 'moderation_log/e1')));
});

test('badge et vedette : donnés par la seule administration', async () => {
  await assertFails(save(profile({ verified: true })));
  await assertFails(save(profile({ featuredAt: serverTimestamp() })));
  await save(profile());
  const mine = awa(as('awa'));
  await assertFails(updateDoc(mine, { verified: true }));
  await assertFails(updateDoc(mine, { featuredAt: serverTimestamp() }));
  await assertFails(updateDoc(awa(admin()), { verified: 'oui' }));
  await assertFails(updateDoc(awa(admin()), { featuredAt: new Date(4e12) }));
  await assertSucceeds(updateDoc(awa(admin()), { verified: true }));
  await assertSucceeds(updateDoc(awa(admin()), { featuredAt: serverTimestamp() }));
  // Le talent modifie sa fiche et garde son badge, sauf s'il change de nom.
  await assertSucceeds(updateDoc(mine, { bio: 'Tenues de fête sur mesure.', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(mine, { name: 'Autre nom' }));
  await assertFails(updateDoc(mine, { featuredAt: deleteField() }));
  await assertSucceeds(updateDoc(mine, { name: 'Autre nom', verified: deleteField() }));
  await assertSucceeds(updateDoc(awa(admin()), { featuredAt: deleteField() }));
});

test('disponibilité : trois choix, par le talent seul', async () => {
  await save(profile());
  await assertSucceeds(updateDoc(awa(as('awa')), { availability: 'busy' }));
  await assertFails(updateDoc(awa(as('awa')), { availability: 'peut-être' }));
  await assertFails(updateDoc(awa(as('ben')), { availability: 'away' }));
  await assertFails(updateDoc(awa(admin()), { availability: 'away' }));
});

const like = (db, by, on = true, change = on ? 1 : -1) => {
  const batch = writeBatch(db);
  const ref = doc(db, 'accounts', by, 'likes', 'awa_p1');
  if (on) batch.set(ref, { profileUid: 'awa', postId: 'p1', at: serverTimestamp() });
  else batch.delete(ref);
  if (change) batch.update(doc(db, 'profiles/awa/posts/p1'), { likes: increment(change) });
  return batch.commit();
};
const total = async () => (await getDoc(doc(as('awa'), 'profiles/awa/posts/p1'))).data().likes;

test('« j’aime » : un par compte, total exact, liste privée', async () => {
  await save(profile());
  await publish(post());
  const p1 = (db) => doc(db, 'profiles/awa/posts/p1');
  await assertFails(updateDoc(p1(as('ben')), { likes: 1000 }));
  await assertFails(updateDoc(p1(as('awa')), { likes: 1000 }));
  await assertFails(updateDoc(p1(as('ben')), { likes: 0 }));
  await assertFails(like(as('ben'), 'ben', true, 0));
  await assertFails(like(as('ben'), 'ben', true, 5));
  await assertFails(like(as('ben'), 'zoe'));
  await assertFails(like(as('awa'), 'awa'));
  await assertFails(like(visitor(), 'ben'));
  const unconfirmed = env.authenticatedContext('neuf', { email: 'neuf@example.com', email_verified: false }).firestore();
  await assertFails(like(unconfirmed, 'neuf'));
  await assertSucceeds(like(as('ben'), 'ben'));
  await assertFails(like(as('ben'), 'ben'));
  await assertSucceeds(like(as('zoe'), 'zoe'));
  if ((await total()) !== 2) throw new Error('total');
  await assertSucceeds(getDocs(collection(as('ben'), 'accounts/ben/likes')));
  await assertFails(getDocs(collection(as('awa'), 'accounts/ben/likes')));
  await assertFails(like(as('ben'), 'ben', false, 0));
  await assertFails(like(as('ben'), 'ben', false, -2));
  await assertSucceeds(like(as('ben'), 'ben', false));
  await assertFails(like(as('ben'), 'ben', false));
  if ((await total()) !== 1) throw new Error('total');
});

test('« j’aime » : compte banni, fiche masquée, activité effacée', async () => {
  await save(profile());
  await publish(post());
  await assertFails(publish(post({ likes: 50 }), 'awa', 'p2'));
  await like(as('zoe'), 'zoe');
  await sanction('banned', 'ben');
  await assertFails(like(as('ben'), 'ben'));
  await updateDoc(awa(as('awa')), { visible: false });
  await assertSucceeds(like(as('zoe'), 'zoe', false));
  await assertFails(like(as('zoe'), 'zoe'));
  await updateDoc(awa(as('awa')), { visible: true });
  await like(as('zoe'), 'zoe');
  await counted(as('awa'), 'posts', 'p1', null);
  await assertSucceeds(like(as('zoe'), 'zoe', false, 0));
});

const demand = (overrides = {}) => ({
  name: 'Ben',
  text: 'Une couturière pour un mariage samedi',
  category: 'Couture et mode',
  country: 'TD',
  province: 'Batha',
  city: 'Ati',
  whatsapp: '+23566000000',
  createdAt: serverTimestamp(),
  ...overrides,
});
const ask = (data = demand(), uid = 'ben', db = as(uid)) => setDoc(doc(db, 'requests', uid), data);

test('demande : une par compte, lisible par tous, champs contrôlés', async () => {
  await assertFails(ask(demand(), 'ben', visitor()));
  await assertFails(ask(demand(), 'ben', as('zoe')));
  await assertFails(ask(demand(), 'sansregles'));
  const unconfirmed = env.authenticatedContext('zoe', { email: 'zoe@example.com', email_verified: false }).firestore();
  await assertFails(ask(demand(), 'zoe', unconfirmed));
  for (const wrong of [
    { text: 'court' }, { text: 'x'.repeat(301) }, { category: 'Autre chose' }, { province: 'Bretagne' },
    { country: 'France' }, { whatsapp: '66000000' }, { prix: 5 }, { createdAt: new Date(2030, 1, 1) },
  ]) await assertFails(ask(demand(wrong)));
  await assertFails(ask(without(demand(), 'whatsapp')));
  await assertSucceeds(ask());
  await assertSucceeds(ask(demand({ country: 'FR', province: 'Bretagne', city: 'Brest' })));
  await assertSucceeds(getDocs(collection(visitor(), 'requests')));
  await assertFails(deleteDoc(doc(as('zoe'), 'requests/ben')));
  await assertSucceeds(deleteDoc(doc(as('ben'), 'requests/ben')));
  await ask();
  await assertSucceeds(deleteDoc(doc(admin(), 'requests/ben')));
  await sanction('banned', 'ben');
  await assertFails(ask());
});

test('demande : signalement', async () => {
  const send = (extra = {}, id = 'zoe_ben_request') =>
    setDoc(doc(as('zoe'), 'reports', id), {
      profileUid: 'ben', reason: 'Arnaque', reporterUid: 'zoe', createdAt: serverTimestamp(), request: true, ...extra,
    });
  await assertFails(send());
  await ask();
  await assertSucceeds(send());
  await assertFails(send({}, 'zoe_ben'));
  await assertFails(send({ request: false }));
  await assertFails(send({ reviewUid: 'awa' }));
});

test('version de l’app : lisible par tous, jamais modifiable par l’app', async () => {
  await assertSucceeds(getDoc(doc(visitor(), 'config/app')));
  await assertFails(setDoc(doc(admin(), 'config/app'), { apk: 99 }));
  await assertFails(getDoc(doc(visitor(), 'config/autre')));
});
