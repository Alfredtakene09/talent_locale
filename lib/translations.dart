/// Texte français de l'app → (arabe, anglais). test/language_test.dart échoue
/// si un texte manque ou ne sert plus.
const translations = <String, (String, String)>{
  // Navigation et menu
  'Accueil': ('الرئيسية', 'Home'),
  'Mon talent': ('موهبتي', 'My talent'),
  'Menu': ('القائمة', 'Menu'),
  'Fermer le menu': ('إغلاق القائمة', 'Close menu'),
  'Mes favoris': ('المفضلة', 'My favourites'),
  'Aide et conseils': ('المساعدة والنصائح', 'Help and tips'),
  'Confidentialité': ('الخصوصية', 'Privacy'),
  'À propos': ('حول التطبيق', 'About'),
  'Changer de langue': ('تغيير اللغة', 'Change language'),
  'Page à consulter : {}': ('الصفحة المطلوبة:\n{}', 'Page to visit: {}'),
  'Talents Locaux est l\'annuaire des talents près de chez vous, au Tchad et dans le monde. Trouvez un artisan, un artiste ou un professionnel et contactez-le directement, sans créer de compte.\n\nVous avez un talent ? Publiez votre fiche, vos photos et vos activités.':
      (
    'Talents Locaux هو دليل المواهب القريبة منك، في تشاد وفي العالم. ابحث عن حرفي أو فنان أو مهني وتواصل معه مباشرة دون إنشاء حساب.\n\nلديك موهبة؟ انشر ملفك وصورك وأنشطتك.',
    'Talents Locaux is the directory of talents near you, in Chad and around the world. Find a craftsperson, an artist or a professional and contact them directly, without an account.\n\nDo you have a talent? Publish your profile, your photos and your activities.',
  ),
  'Une application Fredev': ('تطبيق من Fredev', 'An app by Fredev'),
  'Nous contacter': ('اتصل بنا', 'Contact us'),
  'Fermer': ('إغلاق', 'Close'),
  'Copier': ('نسخ', 'Copy'),
  'Annuler': ('إلغاء', 'Cancel'),
  'Supprimer': ('حذف', 'Delete'),

  // Annuaire
  'Trouvez la bonne personne près de vous': (
    'اعثر على الشخص المناسب بالقرب منك',
    'Find the right person near you',
  ),
  'Nom, métier, ville…': ('الاسم، المهنة، المدينة…', 'Name, trade, town…'),
  'Effacer la recherche': ('مسح البحث', 'Clear search'),
  'Impossible de charger les talents.': (
    'تعذر تحميل المواهب.',
    'Could not load the talents.',
  ),
  'Réessayer': ('إعادة المحاولة', 'Try again'),
  'Aucun talent pour le moment.\nAjoutez le vôtre dans « Mon talent ».': (
    'لا توجد مواهب حاليا.\nأضف موهبتك في «موهبتي».',
    'No talents yet.\nAdd yours in “My talent”.',
  ),
  'Aucun talent ne correspond à votre recherche.': (
    'لا توجد موهبة تطابق بحثك.',
    'No talent matches your search.',
  ),
  'Effacer les filtres': ('مسح عوامل التصفية', 'Clear filters'),
  'Choisir une région': ('اختر منطقة', 'Choose a region'),
  'Provinces': ('الولايات', 'Provinces'),
  'Régions': ('المناطق', 'Regions'),
  'Toutes les régions': ('كل المناطق', 'All regions'),
  'Choisir un pays': ('اختر بلدا', 'Choose a country'),
  'Rechercher un pays': ('ابحث عن بلد', 'Search for a country'),
  'Monde entier': ('العالم كله', 'Worldwide'),
  'Voir dans le monde entier': (
    'البحث في العالم كله',
    'Search worldwide',
  ),
  'Pays': ('البلد', 'Country'),
  'Région ou province': ('المنطقة أو الولاية', 'Region or province'),
  'Toutes les provinces': ('كل الولايات', 'All provinces'),
  'Trier': ('ترتيب', 'Sort'),
  'Actifs': ('الأحدث', 'Active'),
  'Actifs récemment': ('الأحدث نشاطا', 'Recently active'),
  'Mieux notés': ('الأعلى تقييما', 'Top rated'),
  'Nom': ('الاسم', 'Name'),
  'Tous': ('الكل', 'All'),
  'Retirer des favoris': ('إزالة من المفضلة', 'Remove from favourites'),
  'Ajouter aux favoris': ('إضافة إلى المفضلة', 'Add to favourites'),
  'Impossible de charger vos favoris.': (
    'تعذر تحميل المفضلة.',
    'Could not load your favourites.',
  ),
  'Touchez le cœur d\'un talent pour le retrouver ici.': (
    'المس قلب أي موهبة لتجدها هنا.',
    'Tap the heart on a talent to find them here.',
  ),
  'Vos favoris ne sont plus visibles dans l\'annuaire.': (
    'لم تعد المواهب المفضلة لديك ظاهرة في الدليل.',
    'Your favourites are no longer visible in the directory.',
  ),

  // Fiche
  'Partager cette fiche': ('مشاركة هذا الملف', 'Share this profile'),
  'Signaler cette fiche': ('الإبلاغ عن هذا الملف', 'Report this profile'),
  'Partage impossible sur cet appareil.': (
    'المشاركة غير ممكنة على هذا الجهاز.',
    'Sharing is not possible on this device.',
  ),
  'Impossible de charger les activités.': (
    'تعذر تحميل الأنشطة.',
    'Could not load the activities.',
  ),
  'Photos': ('الصور', 'Photos'),
  'Activités': ('الأنشطة', 'Activities'),
  'Appeler': ('اتصال', 'Call'),
  'E-mail': ('البريد الإلكتروني', 'Email'),
  'Aucune application ne peut ouvrir ce lien': (
    'لا يوجد تطبيق يمكنه فتح هذا الرابط',
    'No app can open this link',
  ),
  'Voir la vidéo sur {}': ('مشاهدة الفيديو على {}', 'Watch the video on {}'),
  'Publié {}': ('نُشر {}', 'Posted {}'),
  'Supprimer cette activité': ('حذف هذا النشاط', 'Delete this activity'),
  'Agrandir la photo {}': ('تكبير الصورة {}', 'Enlarge photo {}'),
  'Photo indisponible': ('الصورة غير متوفرة', 'Photo unavailable'),
  'Photo de {}': ('صورة {}', 'Photo of {}'),
  'aujourd\'hui': ('اليوم', 'today'),
  'hier': ('أمس', 'yesterday'),
  'il y a 2 jours': ('قبل يومين', '2 days ago'),
  'il y a {} jours': ('قبل {} أيام', '{} days ago'),
  'le {}': ('بتاريخ {}', 'on {}'),
  'Bonjour, je vous ai trouvé sur Talents Locaux.': (
    'السلام عليكم، وجدتك على Talents Locaux.',
    'Hello, I found you on Talents Locaux.',
  ),
  'WhatsApp : {}': ('WhatsApp: {}', 'WhatsApp: {}'),
  'Téléphone : {}': ('الهاتف:\n{}', 'Phone: {}'),
  'E-mail : {}': ('البريد الإلكتروني:\n{}', 'Email: {}'),
  'Trouvé sur Talents Locaux': (
    'من تطبيق Talents Locaux',
    'Found on Talents Locaux',
  ),

  // Avis et signalements
  'Avis': ('الآراء', 'Reviews'),
  'Note {} sur 5, {} avis': (
    'التقييم {} من 5، عدد الآراء: {}',
    'Rated {} out of 5, reviews: {}',
  ),
  '{} sur 5': ('{} من 5', '{} out of 5'),
  'Impossible de charger les avis.': (
    'تعذر تحميل الآراء.',
    'Could not load the reviews.',
  ),
  'Aucun avis pour le moment.': ('لا توجد آراء حاليا.', 'No reviews yet.'),
  'Donner un avis': ('إبداء رأي', 'Leave a review'),
  'Donner mon avis': ('أبدِ رأيك', 'Leave a review'),
  'Modifier mon avis': ('تعديل رأيي', 'Edit my review'),
  'Pour éviter les faux avis, connectez-vous avec un compte Google. Votre adresse e-mail ne sera pas affichée.':
      (
    'لتجنب الآراء المزيفة، سجل الدخول بحساب Google. لن يظهر بريدك الإلكتروني.',
    'To prevent fake reviews, sign in with a Google account. Your email address will not be shown.',
  ),
  'Continuer avec Google': ('المتابعة بحساب Google', 'Continue with Google'),
  'Vous ne pouvez pas noter votre propre talent.': (
    'لا يمكنك تقييم موهبتك بنفسك.',
    'You cannot rate your own talent.',
  ),
  'Signaler cet avis': ('الإبلاغ عن هذا الرأي', 'Report this review'),
  'Mon avis': ('رأيي', 'My review'),
  'Votre avis sur {}': ('رأيك في {}', 'Your review of {}'),
  '1 étoile': ('التقييم: 1 من 5', '1 star'),
  '{} étoiles': ('التقييم: {} من 5', '{} stars'),
  'Commentaire (facultatif)': ('تعليق (اختياري)', 'Comment (optional)'),
  'Votre nom et votre avis seront publics.': (
    'سيظهر اسمك ورأيك للجميع.',
    'Your name and your review will be public.',
  ),
  'Publier mon avis': ('نشر رأيي', 'Publish my review'),
  'Enregistrer mon avis': ('حفظ رأيي', 'Save my review'),
  'Supprimer mon avis': ('حذف رأيي', 'Delete my review'),
  'Supprimer votre avis ?': ('حذف رأيك؟', 'Delete your review?'),
  'C\'est définitif.': ('لا يمكن التراجع عن ذلك.', 'This cannot be undone.'),
  'Merci, votre avis est publié.': (
    'شكرا، تم نشر رأيك.',
    'Thank you, your review is published.',
  ),
  'Avis supprimé.': ('تم حذف الرأي.', 'Review deleted.'),
  'Choisissez une note de 1 à 5 étoiles.': (
    'اختر تقييما من 1 إلى 5 نجوم.',
    'Choose a rating from 1 to 5 stars.',
  ),
  'Avis non enregistré. Vérifiez votre connexion, puis réessayez.': (
    'لم يُحفظ الرأي. تحقق من اتصالك ثم أعد المحاولة.',
    'Review not saved. Check your connection, then try again.',
  ),
  'Pourquoi signaler cette fiche ?': (
    'لماذا تبلغ عن هذا الملف؟',
    'Why report this profile?',
  ),
  'Pourquoi signaler cet avis ?': (
    'لماذا تبلغ عن هذا الرأي؟',
    'Why report this review?',
  ),
  'Merci, votre signalement a été envoyé.': (
    'شكرا، تم إرسال بلاغك.',
    'Thank you, your report has been sent.',
  ),
  'Signalement non envoyé. Vérifiez votre connexion.': (
    'لم يُرسل البلاغ. تحقق من اتصالك.',
    'Report not sent. Check your connection.',
  ),
  'Faux numéro ou fausse identité': (
    'رقم أو هوية مزيفة',
    'Fake number or fake identity',
  ),
  'Arnaque': ('احتيال', 'Scam'),
  'Contenu choquant': ('محتوى صادم', 'Shocking content'),
  'Autre raison': ('سبب آخر', 'Other reason'),

  // Compte
  'Inscription': ('إنشاء حساب', 'Sign up'),
  'Connexion': ('تسجيل الدخول', 'Sign in'),
  'Votre e-mail de connexion reste privé. Vous choisirez ensuite les coordonnées à afficher sur votre fiche.':
      (
    'يبقى بريدك الإلكتروني لتسجيل الدخول خاصا. ستختار لاحقا وسائل الاتصال التي تظهر في ملفك.',
    'Your sign-in email stays private. You will then choose the contact details to show on your profile.',
  ),
  'ou avec votre e-mail': ('أو ببريدك الإلكتروني', 'or with your email'),
  'E-mail requis': ('البريد الإلكتروني مطلوب', 'Email required'),
  'Mot de passe': ('كلمة المرور', 'Password'),
  '6 caractères minimum': ('6 أحرف على الأقل', 'At least 6 characters'),
  'Mot de passe requis': ('كلمة المرور مطلوبة', 'Password required'),
  'Créer mon compte': ('إنشاء حسابي', 'Create my account'),
  'Se connecter': ('دخول', 'Sign in'),
  'Un instant…': ('لحظة…', 'One moment…'),
  'J\'ai déjà un compte': ('لدي حساب بالفعل', 'I already have an account'),
  'Créer un compte': ('إنشاء حساب', 'Create an account'),
  'Mot de passe oublié ?': ('نسيت كلمة المرور؟', 'Forgot your password?'),
  'Saisissez d\'abord votre e-mail.': (
    'أدخل بريدك الإلكتروني أولا.',
    'Enter your email first.',
  ),
  'Si un compte existe, un e-mail a été envoyé.': (
    'إذا كان الحساب موجودا، فقد أُرسلت رسالة إلى بريدك.',
    'If an account exists, an email has been sent.',
  ),
  'E-mail ou mot de passe incorrect.': (
    'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
    'Incorrect email or password.',
  ),
  'Un compte existe déjà avec cet e-mail.': (
    'يوجد حساب بهذا البريد الإلكتروني.',
    'An account already exists with this email.',
  ),
  'Ce compte Google est déjà utilisé. Déconnectez-vous d\'abord, puis réessayez.':
      (
    'حساب Google هذا مستخدم بالفعل. سجل الخروج أولا ثم أعد المحاولة.',
    'This Google account is already in use. Sign out first, then try again.',
  ),
  'Ce n\'est pas le compte Google de cette fiche.': (
    'هذا ليس حساب Google الخاص بهذا الملف.',
    'This is not the Google account of this profile.',
  ),
  'Mot de passe trop court (6 caractères minimum).': (
    'كلمة المرور قصيرة جدا (6 أحرف على الأقل).',
    'Password too short (at least 6 characters).',
  ),
  'Adresse e-mail invalide.': (
    'عنوان البريد الإلكتروني غير صالح.',
    'Invalid email address.',
  ),
  'Pas de connexion Internet.': (
    'لا يوجد اتصال بالإنترنت.',
    'No Internet connection.',
  ),
  'Trop de tentatives. Réessayez plus tard.': (
    'محاولات كثيرة. أعد المحاولة لاحقا.',
    'Too many attempts. Try again later.',
  ),
  'Une erreur est survenue. Réessayez.': (
    'حدث خطأ. أعد المحاولة.',
    'Something went wrong. Try again.',
  ),

  // Mon talent
  'Faites connaître votre talent.\n\nCréez votre fiche, publiez vos photos, vos vidéos et vos activités. Les visiteurs vous contactent directement.':
      (
    'عرّف الناس بموهبتك.\n\nأنشئ ملفك وانشر صورك وفيديوهاتك وأنشطتك. يتواصل معك الزوار مباشرة.',
    'Make your talent known.\n\nCreate your profile, publish your photos, videos and activities. Visitors contact you directly.',
  ),
  'Promouvoir mon talent': ('الترويج لموهبتي', 'Promote my talent'),
  'Action impossible. Vérifiez votre connexion, puis réessayez.': (
    'تعذر تنفيذ العملية. تحقق من اتصالك ثم أعد المحاولة.',
    'Action failed. Check your connection, then try again.',
  ),
  'Masquer votre fiche ?': ('إخفاء ملفك؟', 'Hide your profile?'),
  'Elle disparaîtra de l\'annuaire. Vous pourrez la réafficher à tout moment.':
      (
    'سيختفي من الدليل. يمكنك إظهاره من جديد في أي وقت.',
    'It will disappear from the directory. You can show it again at any time.',
  ),
  'Masquer': ('إخفاء', 'Hide'),
  'Fiche masquée.': ('تم إخفاء الملف.', 'Profile hidden.'),
  'Fiche de nouveau visible.': (
    'أصبح الملف ظاهرا من جديد.',
    'Profile visible again.',
  ),
  'Supprimer cette activité ?': ('حذف هذا النشاط؟', 'Delete this activity?'),
  'Ses photos seront supprimées aussi. C\'est définitif.': (
    'ستُحذف صوره أيضا. لا يمكن التراجع عن ذلك.',
    'Its photos will be deleted too. This cannot be undone.',
  ),
  'Activité supprimée.': ('تم حذف النشاط.', 'Activity deleted.'),
  'Compte': ('الحساب', 'Account'),
  'Masquer ma fiche': ('إخفاء ملفي', 'Hide my profile'),
  'Afficher ma fiche': ('إظهار ملفي', 'Show my profile'),
  'Se déconnecter': ('تسجيل الخروج', 'Sign out'),
  'Supprimer mon compte': ('حذف حسابي', 'Delete my account'),
  'Impossible de charger votre fiche.': (
    'تعذر تحميل ملفك.',
    'Could not load your profile.',
  ),
  'Votre compte est prêt.\nCréez votre fiche pour apparaître dans l\'annuaire.':
      (
    'حسابك جاهز.\nأنشئ ملفك لتظهر في الدليل.',
    'Your account is ready.\nCreate your profile to appear in the directory.',
  ),
  'Créer ma fiche': ('إنشاء ملفي', 'Create my profile'),
  'Votre fiche est masquée': ('ملفك مخفي', 'Your profile is hidden'),
  'Afficher': ('إظهار', 'Show'),
  'Publier une activité': ('نشر نشاط', 'Publish an activity'),
  'Modifier ma fiche': ('تعديل ملفي', 'Edit my profile'),
  'Partager ma fiche': ('مشاركة ملفي', 'Share my profile'),
  'Supprimer mon compte ?': ('حذف حسابي؟', 'Delete my account?'),
  'Votre fiche, vos photos, vos activités et vos avis seront supprimés définitivement.':
      (
    'سيُحذف ملفك وصورك وأنشطتك وآراؤك نهائيا.',
    'Your profile, photos, activities and reviews will be permanently deleted.',
  ),
  'Google vous demandera de confirmer votre compte.': (
    'سيطلب منك Google تأكيد حسابك.',
    'Google will ask you to confirm your account.',
  ),
  'Votre mot de passe': ('كلمة المرور الخاصة بك', 'Your password'),
  'Suppression…': ('جارٍ الحذف…', 'Deleting…'),
  'Suppression incomplète. Réessayez.': (
    'لم يكتمل الحذف. أعد المحاولة.',
    'Deletion incomplete. Try again.',
  ),

  // Formulaires
  'Entre {} et {} caractères': (
    'بين {} و{} حرفا',
    'Between {} and {} characters',
  ),
  'Photo trop lourde. Essayez avec une autre.': (
    'الصورة كبيرة جدا. جرب صورة أخرى.',
    'Photo too large. Try another one.',
  ),
  'Impossible d\'ouvrir vos photos.': (
    'تعذر فتح صورك.',
    'Could not open your photos.',
  ),
  'Envoi en cours…': ('جارٍ الإرسال…', 'Sending…'),
  'Numéro invalide': ('رقم غير صالح', 'Invalid number'),
  'Vérifiez les champs signalés en rouge.': (
    'تحقق من الخانات المشار إليها بالأحمر.',
    'Check the fields marked in red.',
  ),
  'Fiche enregistrée, mais la photo n\'a pas pu être envoyée. Réessayez plus tard avec « Modifier ma fiche ».':
      (
    'تم حفظ الملف، لكن تعذر إرسال الصورة. أعد المحاولة لاحقا من «تعديل ملفي».',
    'Profile saved, but the photo could not be sent. Try again later with “Edit my profile”.',
  ),
  'Fiche non enregistrée{}. Vérifiez votre connexion, puis réessayez.': (
    'لم يُحفظ الملف{}. تحقق من اتصالك ثم أعد المحاولة.',
    'Profile not saved{}. Check your connection, then try again.',
  ),
  'Changer la photo': ('تغيير الصورة', 'Change photo'),
  'Ajouter une photo': ('إضافة صورة', 'Add a photo'),
  'Retirer': ('إزالة', 'Remove'),
  'Nom affiché': ('الاسم الظاهر', 'Display name'),
  'Métier ou talent': ('المهنة أو الموهبة', 'Trade or talent'),
  'Ex. Couturière, guitariste': (
    'مثال: خياطة، عازف جيتار',
    'E.g. Dressmaker, guitarist',
  ),
  'Catégorie': ('الفئة', 'Category'),
  'Province': ('الولاية', 'Province'),
  'Ville': ('المدينة', 'Town'),
  'Présentation': ('نبذة', 'About you'),
  'Ce que vous faites, votre expérience, vos tarifs…': (
    'ما تقوم به، خبرتك، أسعارك…',
    'What you do, your experience, your prices…',
  ),
  'Comment vous contacter ?': ('كيف يتواصلون معك؟', 'How to contact you?'),
  'Au moins un moyen de contact. Tout le monde pourra voir ceux que vous indiquez ici.':
      (
    'وسيلة اتصال واحدة على الأقل. سيرى الجميع ما تكتبه هنا.',
    'At least one contact method. Everyone will see the ones you enter here.',
  ),
  'Ex. 66 00 00 00': ('66 00 00 00', 'E.g. 66 00 00 00'),
  'Indiquez au moins un moyen de contact': (
    'أدخل وسيلة اتصال واحدة على الأقل',
    'Enter at least one contact method',
  ),
  'Téléphone (appels)': ('الهاتف (مكالمات)', 'Phone (calls)'),
  'E-mail de contact': ('بريد إلكتروني للتواصل', 'Contact email'),
  'Adresse e-mail invalide': (
    'عنوان البريد الإلكتروني غير صالح',
    'Invalid email address',
  ),
  'Publier ma fiche': ('نشر ملفي', 'Publish my profile'),
  'Enregistrer': ('حفظ', 'Save'),
  'Choix requis': ('الاختيار مطلوب', 'Please choose'),
  'Activité non publiée. Vérifiez votre connexion, puis réessayez.': (
    'لم يُنشر النشاط. تحقق من اتصالك ثم أعد المحاولة.',
    'Activity not published. Check your connection, then try again.',
  ),
  'Votre activité': ('نشاطك', 'Your activity'),
  'Nouvelle création, événement, réalisation…': (
    'عمل جديد، فعالية، إنجاز…',
    'New creation, event, project…',
  ),
  'Retirer la photo {}': ('إزالة الصورة {}', 'Remove photo {}'),
  'Ajouter des photos ({}/{})': ('إضافة صور ({}/{})', 'Add photos ({}/{})'),
  'Lien vidéo (facultatif)': ('رابط فيديو (اختياري)', 'Video link (optional)'),
  'YouTube, TikTok, Facebook ou Instagram': (
    'YouTube أو TikTok أو Facebook أو Instagram',
    'YouTube, TikTok, Facebook or Instagram',
  ),
  'Collez un lien https de YouTube, TikTok, Facebook ou Instagram': (
    'ألصق رابط https من YouTube أو TikTok أو Facebook أو Instagram',
    'Paste an https link from YouTube, TikTok, Facebook or Instagram',
  ),
  'Publier': ('نشر', 'Publish'),
  'Envoi de la photo {} sur {}…': (
    'جارٍ إرسال الصورة {} من {}…',
    'Sending photo {} of {}…',
  ),
  'Publication…': ('جارٍ النشر…', 'Publishing…'),

  // Aide
  'Trouver un talent': ('البحث عن موهبة', 'Find a talent'),
  'Choisissez votre pays, un autre, ou le monde entier.': (
    'اختر بلدك أو بلدا آخر أو العالم كله.',
    'Choose your country, another one, or the whole world.',
  ),
  'Cherchez un nom, un métier ou une ville.': (
    'ابحث باسم أو مهنة أو مدينة.',
    'Search for a name, a trade or a town.',
  ),
  'Filtrez par région et par catégorie.': (
    'صفِّ النتائج حسب المنطقة والفئة.',
    'Filter by region and category.',
  ),
  'Contactez la personne directement, sans créer de compte.': (
    'تواصل مع الشخص مباشرة دون إنشاء حساب.',
    'Contact the person directly, without an account.',
  ),
  'Touchez le cœur pour la retrouver dans vos favoris.': (
    'المس القلب لتجده في المفضلة.',
    'Tap the heart to find them in your favourites.',
  ),
  'Après une prestation, donnez votre avis sur sa fiche avec un compte Google.':
      (
    'بعد الحصول على الخدمة، أبدِ رأيك في ملفه بحساب Google.',
    'After a service, leave a review on their profile with a Google account.',
  ),
  'Promouvoir votre talent': ('الترويج لموهبتك', 'Promote your talent'),
  'Inscrivez-vous dans « Mon talent ».': (
    'أنشئ حسابا في «موهبتي».',
    'Sign up in “My talent”.',
  ),
  'Créez votre fiche et choisissez les coordonnées à montrer.': (
    'أنشئ ملفك واختر وسائل الاتصال التي تظهر.',
    'Create your profile and choose the contact details to show.',
  ),
  'Publiez vos photos, vos activités et vos liens vidéo.': (
    'انشر صورك وأنشطتك وروابط الفيديو.',
    'Publish your photos, activities and video links.',
  ),
  'Rester prudent': ('كن حذرا', 'Stay safe'),
  'Évitez de payer d\'avance une personne que vous ne connaissez pas.': (
    'تجنب الدفع مقدما لشخص لا تعرفه.',
    'Avoid paying in advance someone you do not know.',
  ),
  'Pour un premier rendez-vous, préférez un lieu public.': (
    'في اللقاء الأول، اختر مكانا عاما.',
    'For a first meeting, choose a public place.',
  ),
  'Une fiche vous semble fausse ou choquante ? Ouvrez-la, puis touchez le drapeau pour la signaler. Vous pouvez aussi bloquer ce talent dans « Plus d\'options ».':
      (
    'هل يبدو لك ملف مزيفا أو صادما؟ افتحه ثم المس العلم للإبلاغ عنه. يمكنك أيضا حظر هذه الموهبة من « خيارات أخرى ».',
    'Does a profile look fake or shocking? Open it, then tap the flag to report it. You can also block this talent in “More options”.',
  ),

  // Catégories
  'Couture et mode': ('الخياطة والأزياء', 'Sewing and fashion'),
  'Coiffure et beauté': ('الحلاقة والتجميل', 'Hair and beauty'),
  'Cuisine et pâtisserie': ('الطبخ والحلويات', 'Cooking and pastry'),
  'Musique': ('موسيقى', 'Music'),
  'Danse et théâtre': ('الرقص والمسرح', 'Dance and theatre'),
  'Photo et vidéo': ('التصوير والفيديو', 'Photo and video'),
  'Arts et design': ('الفنون والتصميم', 'Arts and design'),
  'Artisanat': ('الحرف اليدوية', 'Crafts'),
  'Bâtiment et réparation': ('البناء والإصلاح', 'Building and repairs'),
  'Informatique': ('المعلوماتية', 'Computing'),
  'Cours et formation': ('الدروس والتدريب', 'Lessons and training'),
  'Sport': ('رياضة', 'Sport'),
  'Autre': ('أخرى', 'Other'),

  // Provinces : l'anglais garde les noms officiels.
  'Barh el Gazel': ('بحر الغزال', 'Barh el Gazel'),
  'Batha': ('البطحاء', 'Batha'),
  'Borkou': ('بوركو', 'Borkou'),
  'Chari-Baguirmi': ('شاري باقرمي', 'Chari-Baguirmi'),
  'Ennedi-Est': ('إنيدي الشرقية', 'Ennedi-Est'),
  'Ennedi-Ouest': ('إنيدي الغربية', 'Ennedi-Ouest'),
  'Guéra': ('قيرا', 'Guéra'),
  'Hadjer-Lamis': ('حجر لميس', 'Hadjer-Lamis'),
  'Kanem': ('كانم', 'Kanem'),
  'Lac': ('البحيرة', 'Lac'),
  'Logone Occidental': ('لوقون الغربية', 'Logone Occidental'),
  'Logone Oriental': ('لوقون الشرقية', 'Logone Oriental'),
  'Mandoul': ('ماندول', 'Mandoul'),
  'Mayo-Kebbi Est': ('مايو كيبي الشرقية', 'Mayo-Kebbi Est'),
  'Mayo-Kebbi Ouest': ('مايو كيبي الغربية', 'Mayo-Kebbi Ouest'),
  'Moyen-Chari': ('شاري الأوسط', 'Moyen-Chari'),
  'N\'Djamena': ('انجمينا', 'N\'Djamena'),
  'Ouaddaï': ('وداي', 'Ouaddaï'),
  'Salamat': ('سلامات', 'Salamat'),
  'Sila': ('سيلا', 'Sila'),
  'Tandjilé': ('تانجيلي', 'Tandjilé'),
  'Tibesti': ('تيبستي', 'Tibesti'),
  'Wadi Fira': ('وادي فيرا', 'Wadi Fira'),

  // Règles d'utilisation, comptes et administration
  'Règles d\'utilisation': ('قواعد الاستخدام', 'Terms of use'),
  'Avoir 18 ans ou plus, avec une seule fiche par personne.': (
    'أن يكون عمرك 18 سنة أو أكثر، وملف واحد لكل شخص.',
    'Be 18 or older, with only one profile per person.'
  ),
  'Donner sa vraie identité et ses propres contacts. Ils sont visibles par tous.':
      (
    'استخدام هويتك الحقيقية ووسائل الاتصال الخاصة بك. وهي ظاهرة للجميع.',
    'Use your real identity and your own contact details. Everyone can see them.'
  ),
  'Publier seulement des photos et des vidéos que vous avez le droit d\'utiliser.':
      (
    'نشر الصور والفيديوهات التي يحق لك استخدامها فقط.',
    'Only post photos and videos you have the right to use.'
  ),
  'Sont interdits : arnaque, contenu sexuel, violence, haine, harcèlement, produits illégaux et faux avis.':
      (
    'يُمنع: الاحتيال والمحتوى الجنسي والعنف والكراهية والتحرش والمنتجات غير القانونية والآراء المزيفة.',
    'Not allowed: scams, sexual content, violence, hate, harassment, illegal products and fake reviews.'
  ),
  'Sanctions : avertissement, fiche masquée, puis bannissement. Un cas grave entraîne un bannissement immédiat.':
      (
    'العقوبات: إنذار، ثم إخفاء الملف، ثم الحظر. الحالات الخطيرة تؤدي إلى حظر فوري.',
    'Penalties: warning, hidden profile, then ban. Serious cases lead to an immediate ban.'
  ),
  'Pour contester une décision, écrivez à {}.': (
    'للاعتراض على قرار، اكتب إلى {}.',
    'To appeal a decision, write to {}.'
  ),
  'Fredev met les personnes en contact, mais ne garantit ni le travail ni les paiements.':
      (
    'تربط Fredev بين الناس، لكنها لا تضمن العمل ولا المدفوعات.',
    'Fredev puts people in touch, but does not guarantee the work or the payments.'
  ),
  'Lire le texte complet': ('قراءة النص الكامل', 'Read the full text'),
  'J\'ai 18 ans ou plus et j\'accepte ces règles.': (
    'عمري 18 سنة أو أكثر وأوافق على هذه القواعد.',
    'I am 18 or older and I accept these terms.'
  ),
  'Accepter et continuer': ('الموافقة والمتابعة', 'Accept and continue'),
  'Confirmez d\'abord votre adresse e-mail.': (
    'أكّد بريدك الإلكتروني أولا.',
    'Confirm your email address first.'
  ),
  'Votre compte est banni.': ('حسابك محظور.', 'Your account is banned.'),
  'La suppression de ce compte est commencée. Terminez-la dans « Mon talent », menu « Compte ».':
      (
    'بدأ حذف هذا الحساب. أكمله في « موهبتي »، قائمة « الحساب ».',
    'Deletion of this account has started. Finish it in “My talent”, “Account” menu.'
  ),
  'Avertissement': ('إنذار', 'Warning'),
  'Fiche masquée par l\'administrateur': (
    'ملف أخفاه المشرف',
    'Profile hidden by the administrator'
  ),
  'Compte banni': ('حساب محظور', 'Banned account'),
  'Motif : {}': ('السبب: {}', 'Reason: {}'),
  'Signaler': ('إبلاغ', 'Report'),
  'Pour éviter les faux signalements, connectez-vous avec un compte Google. La personne ne saura pas qui l\'a signalée.':
      (
    'لتجنب البلاغات الكاذبة، سجّل الدخول بحساب Google. لن يعرف الشخص من أبلغ عنه.',
    'To prevent false reports, sign in with a Google account. The person will not know who reported them.'
  ),
  'Supprimer cet avis': ('حذف هذا الرأي', 'Delete this review'),
  'Merci, votre adresse est confirmée.': (
    'شكرا، تم تأكيد بريدك.',
    'Thank you, your address is confirmed.'
  ),
  'Adresse pas encore confirmée. Ouvrez le lien reçu par e-mail.': (
    'لم يتم تأكيد البريد بعد. افتح الرابط الذي وصلك بالبريد.',
    'Address not confirmed yet. Open the link you received by email.'
  ),
  'E-mail envoyé. Regardez aussi dans les courriers indésirables.': (
    'تم إرسال الرسالة. انظر أيضا في البريد غير المرغوب فيه.',
    'Email sent. Check your spam folder too.'
  ),
  'Confirmez votre adresse e-mail': (
    'أكّد بريدك الإلكتروني',
    'Confirm your email address'
  ),
  'Ouvrez le lien envoyé à {}, puis revenez ici. C\'est nécessaire pour publier.':
      (
    'افتح الرابط المرسل إلى {} ثم عد إلى هنا. هذا ضروري للنشر.',
    'Open the link sent to {}, then come back here. This is needed to publish.'
  ),
  'J\'ai confirmé': ('لقد أكّدت', 'I have confirmed'),
  'Renvoyer l\'e-mail': ('إعادة إرسال الرسالة', 'Resend the email'),
  'Corrigez votre fiche, puis écrivez à {} pour la réafficher.': (
    'صحّح ملفك، ثم اكتب إلى {} لإظهاره من جديد.',
    'Correct your profile, then write to {} to have it shown again.'
  ),
  'Talents bloqués': ('المواهب المحظورة', 'Blocked talents'),
  'Administration': ('الإدارة', 'Administration'),
  'Aucun talent bloqué.': ('لا توجد مواهب محظورة.', 'No blocked talents.'),
  'Fiche indisponible': ('ملف غير متاح', 'Profile unavailable'),
  'Débloquer': ('إلغاء الحظر', 'Unblock'),
  'Talent bloqué. Pour le revoir : menu, « Talents bloqués ».': (
    'تم الحظر. لرؤيته من جديد: القائمة، « المواهب المحظورة ».',
    'Talent blocked. To see them again: menu, “Blocked talents”.'
  ),
  'Plus d\'options': ('خيارات أخرى', 'More options'),
  'Bloquer ce talent': ('حظر هذه الموهبة', 'Block this talent'),
  'Supprimer cet avis ?': ('حذف هذا الرأي؟', 'Delete this review?'),
  'C\'est fait.': ('تم.', 'Done.'),
  'Supprimer la fiche de {}, ses photos, ses activités et ses avis ?': (
    'حذف ملف {} مع الصور والأنشطة والآراء؟',
    'Delete {}\'s profile, photos, activities and reviews?'
  ),
  'Lever la sanction': ('رفع العقوبة', 'Lift the penalty'),
  'Avertir': ('إنذار الموهبة', 'Warn'),
  'Masquer la fiche': ('إخفاء الملف', 'Hide the profile'),
  'Bannir': ('حظر الحساب', 'Ban'),
  'Corriger la catégorie ou le lieu': (
    'تصحيح الفئة أو المكان',
    'Correct the category or place'
  ),
  'Supprimer la fiche': ('حذف الملف', 'Delete the profile'),
  'Précision (facultatif)': ('توضيح (اختياري)', 'Details (optional)'),
  'Le talent verra ce texte.': (
    'سيرى صاحب الموهبة هذا النص.',
    'The talent will see this text.'
  ),
  'Appliquer': ('تطبيق', 'Apply'),
  'Cette fiche n\'existe plus.': (
    'لم يعد هذا الملف موجودا.',
    'This profile no longer exists.'
  ),
  'Signalements': ('البلاغات', 'Reports'),
  'Fiches': ('الملفات', 'Profiles'),
  'Sanctions': ('العقوبات', 'Penalties'),
  'Journal': ('السجل', 'Log'),
  'Accès impossible. Déconnectez-vous, puis reconnectez-vous avec le compte Google administrateur.':
      (
    'لا يمكن الدخول. سجّل الخروج، ثم ادخل من جديد بحساب Google الخاص بالمشرف.',
    'Access denied. Sign out, then sign in again with the administrator\'s Google account.'
  ),
  'Aucun signalement à traiter.': (
    'لا توجد بلاغات للمعالجة.',
    'No reports to review.'
  ),
  'Aucune sanction en cours.': (
    'لا توجد عقوبات حالية.',
    'No current penalties.'
  ),
  'Aucune action pour le moment.': (
    'لا توجد إجراءات حتى الآن.',
    'No actions yet.'
  ),
  'Concerne un avis': ('يتعلق برأي', 'About a review'),
  'Marquer comme traité': ('وضع علامة تمت المعالجة', 'Mark as handled'),
  'Lever': ('رفع', 'Lift'),
  'Fiche masquée': ('ملف مخفي', 'Hidden profile'),
  'Sanction levée': ('رُفعت العقوبة', 'Penalty lifted'),
  'Catégorie ou lieu corrigé': (
    'تم تصحيح الفئة أو المكان',
    'Category or place corrected'
  ),
  'Fiche supprimée': ('تم حذف الملف', 'Profile deleted'),
  'Activité supprimée': ('تم حذف النشاط', 'Activity deleted'),
  'Avis supprimé': ('تم حذف الرأي', 'Review deleted'),
  'Signalement traité': ('تمت معالجة البلاغ', 'Report handled'),
  'Impossible de charger cette liste.': (
    'تعذر تحميل هذه القائمة.',
    'Unable to load this list.'
  ),

  // Vitrine
  'Seuls les talents avec le badge « Vérifié » ont été contrôlés par Fredev. Restez prudent avec les autres.':
      (
    'المواهب التي تحمل شارة « موثّق » فقط تحققت منها Fredev. كن حذرا مع الآخرين.',
    'Only talents with the “Verified” badge have been checked by Fredev. Be careful with the others.'
  ),
  'Vérifié par Fredev': ('موثّق من Fredev', 'Verified by Fredev'),
  'Changer de nom retire le badge « Vérifié ».': (
    'تغيير الاسم يزيل شارة « موثّق ».',
    'Changing your name removes the “Verified” badge.'
  ),
  'Talent de la semaine': ('موهبة الأسبوع', 'Talent of the week'),
  'Nouveaux talents': ('مواهب جديدة', 'New talents'),
  'Tous les talents': ('كل المواهب', 'All talents'),
  'Badge « Vérifié » accordé': (
    'مُنحت شارة « موثّق »',
    '“Verified” badge given'
  ),
  'Badge « Vérifié » retiré': (
    'أُزيلت شارة « موثّق »',
    '“Verified” badge removed'
  ),
  'Retiré de la vedette': ('أُزيل من موهبة الأسبوع', 'No longer featured'),
  'Retirer de la vedette': ('إزالة من موهبة الأسبوع', 'Stop featuring'),
  'Choisir comme talent de la semaine': (
    'اختيار كموهبة الأسبوع',
    'Choose as talent of the week'
  ),
  'Retirer le badge « Vérifié »': (
    'إزالة شارة « موثّق »',
    'Remove the “Verified” badge'
  ),
  'Accorder le badge « Vérifié »': (
    'منح شارة « موثّق »',
    'Give the “Verified” badge'
  ),

  // Disponibilité et partage
  'Disponible': ('متاح', 'Available'),
  'Occupé': ('مشغول', 'Busy'),
  'En congé': ('في إجازة', 'Away'),
  'Votre disponibilité': ('حالة توفرك', 'Your availability'),
  'Disponibilité mise à jour.': (
    'تم تحديث حالة التوفر.',
    'Availability updated.'
  ),
  'Affichez d\'abord votre fiche pour la partager.': (
    'أظهر ملفك أولا لمشاركته.',
    'Show your profile first to share it.'
  ),
  'Envoyer le lien': ('إرسال الرابط', 'Send the link'),
  'La fiche s\'ouvre dans un navigateur, même sans l\'application.': (
    'يُفتح الملف في المتصفح، حتى بدون التطبيق.',
    'The profile opens in a browser, even without the app.'
  ),
  'Carte avec QR code': ('بطاقة مع رمز QR', 'Card with QR code'),
  'Une image à envoyer ou à imprimer.': (
    'صورة للإرسال أو للطباعة.',
    'An image to send or print.'
  ),
  'Partager la carte': ('مشاركة البطاقة', 'Share the card'),
  'QR code de la fiche': ('رمز QR للملف', 'Profile QR code'),
  'Scannez pour voir ma fiche': (
    'امسح الرمز لرؤية ملفي',
    'Scan to see my profile'
  ),

  // Vie de l'app
  'Nouveautés': ('الجديد', 'News'),
  'J\'aime': ('أعجبني', 'Like'),
  'Pour compter chaque personne une seule fois, connectez-vous avec un compte Google.':
      (
    'لاحتساب كل شخص مرة واحدة فقط، سجّل الدخول بحساب Google.',
    'To count each person only once, sign in with a Google account.'
  ),
  'Touchez le cœur d\'un talent pour suivre ses activités ici.': (
    'المس قلب موهبة لمتابعة أنشطتها هنا.',
    'Tap a talent\'s heart to follow their activities here.'
  ),
  'Aucune activité pour le moment.': (
    'لا توجد أنشطة حاليا.',
    'No activity yet.'
  ),

  // Je cherche, mises à jour et avis
  'Pourquoi signaler cette demande ?': (
    'لماذا تبلغ عن هذا الطلب؟',
    'Why report this request?'
  ),
  'Demande « Je cherche »': ('طلب «أبحث عن»', '“I\'m looking for” request'),
  'Demande supprimée': ('حُذف الطلب', 'Request deleted'),
  'Publier ma demande': ('نشر طلبي', 'Post my request'),
  'Pour éviter les fausses demandes, connectez-vous avec un compte Google. Votre adresse e-mail ne sera pas affichée.':
      (
    'لتجنب الطلبات الوهمية، سجّل الدخول بحساب Google. لن يظهر عنوان بريدك الإلكتروني.',
    'To avoid fake requests, sign in with a Google account. Your email address will not be shown.'
  ),
  'Je cherche': ('أبحث عن', 'Looking for'),
  'Impossible de charger les demandes.': (
    'تعذر تحميل الطلبات.',
    'Could not load the requests.'
  ),
  'Aucune demande pour le moment.\nPubliez la vôtre : les talents vous contacteront.':
      (
    'لا توجد طلبات حاليا.\nانشر طلبك وستتصل بك المواهب.',
    'No requests yet.\nPost yours and talents will contact you.'
  ),
  'Cette demande n\'existe plus.': (
    'لم يعد هذا الطلب موجودا.',
    'This request no longer exists.'
  ),
  'Signaler cette demande': ('الإبلاغ عن هذا الطلب', 'Report this request'),
  'Modifier ma demande': ('تعديل طلبي', 'Edit my request'),
  'Bonjour, je réponds à votre demande sur Talents Locaux : « {} »': (
    'السلام عليكم، أرد على طلبك في Talents Locaux: «{}»',
    'Hello, I am replying to your request on Talents Locaux: “{}”'
  ),
  'Supprimer cette demande ?': ('حذف هذا الطلب؟', 'Delete this request?'),
  'Supprimer la demande': ('حذف الطلب', 'Delete the request'),
  'Votre demande est publiée.': ('نُشر طلبك.', 'Your request is posted.'),
  'Supprimer votre demande ?': ('حذف طلبك؟', 'Delete your request?'),
  'Demande supprimée.': ('حُذف الطلب.', 'Request deleted.'),
  'Ce que vous cherchez': ('ما الذي تبحث عنه', 'What you are looking for'),
  'Ex. Une couturière pour un mariage samedi': (
    'مثال: خياطة لحفل زفاف يوم السبت',
    'E.g. A dressmaker for a wedding on Saturday'
  ),
  'Tout le monde verra votre demande, votre nom et vos numéros pendant 30 jours. Supprimez-la dès que vous avez trouvé.':
      (
    'سيرى الجميع طلبك واسمك وأرقامك لمدة 30 يوما. احذفه بمجرد أن تجد ما تبحث عنه.',
    'Everyone will see your request, your name and your numbers for 30 days. Delete it once you have found someone.'
  ),
  'Supprimer ma demande': ('حذف طلبي', 'Delete my request'),
  'Une nouvelle version est disponible.': (
    'تتوفر نسخة جديدة.',
    'A new version is available.'
  ),
  'Mettre à jour': ('تحديث', 'Update'),
  'Plus tard': ('لاحقا', 'Later'),
  'Noter l\'app': ('تقييم التطبيق', 'Rate the app'),
  'Vous ne trouvez pas ? Publiez votre besoin dans « Je cherche » : les talents vous contacteront.':
      (
    'لم تجد ما تريد؟ انشر حاجتك في «أبحث عن» وستتصل بك المواهب.',
    'Can\'t find anyone? Post what you need in “Looking for” and talents will contact you.'
  ),
};
