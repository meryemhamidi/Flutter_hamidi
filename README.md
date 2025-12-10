# Smart App Hamidi

Application Flutter multi‑plateforme (mobile, desktop, web) combinant authentification Firebase, tableau de bord personnalisé, classification d’images (Fruit Lens) via TensorFlow Lite, et chatbot EMSI adossé à un moteur local (Ollama) alimenté par une brochure PDF.

## Objectif et contexte
Fournir une démo complète pour l’EMSI : authentification, personnalisation (profil/thème), reconnaissance de fruits et assistant conversationnel basé sur la brochure de l’école. L’app met en avant la gestion d’état centrale (`UserSession`) et une expérience cohérente entre mobile et web (Fruit Lens dispose d’une implémentation native et Web distinctes).

## Architecture & structure du projet
```
lib/
  main.dart                # Point d’entrée, initialisation Firebase, routes, thème dynamique
  services/
    auth_service.dart      # Auth Firebase (inscription/connexion/déconnexion)
    chat_service.dart      # RAG local : extraction PDF + appels streaming à Ollama
    user_session.dart      # Session utilisateur, profil, couleurs, mode sombre
  components/
    profile_dialog.dart    # Édition profil (avatar/badge)
    theme_dialogs.dart     # Personnalisation des couleurs + mode sombre
  screens/
    login_screen.dart      # Connexion Firebase + saisie du nom affiché
    register_screen.dart   # Inscription Firebase
    home_screen.dart       # Tableau de bord (navigation, profil, thèmes, logout)
    fruit_screen.dart      # Export conditionnel vers fruit_screen_native.dart / fruit_screen_web.dart
    chat_screen.dart       # Chatbot EMSI avec streaming markdown
assets/
  images/                  # avatar.png, logo.png
  models/                  # fruit_model.tflite, labels.txt
  docs/                    # brochure.pdf (base de connaissances chatbot)
capture/                   # Captures d’écran à référencer dans le README
```

## Composants et rôles principaux
- **main.dart** : Initialise Firebase (`firebase_options.dart`), teste la présence des assets modèles, définit les routes et applique le thème issu de `UserSession`.
- **UserSession** (`services/user_session.dart`) : Stocke email/username, avatar ou badge, couleurs (primary, background, buttons, icons) et mode sombre. Sert de source de vérité pour les widgets via `ListenableBuilder`.
- **AuthService** : Enveloppe simple autour de `FirebaseAuth` pour login/inscription/déconnexion.
- **Login/Register screens** : Formulaires validés. `login_screen.dart` déclenche un dialogue pour saisir le nom d’affichage après connexion.
- **Home** (`home_screen.dart`) : Tableau de bord avec navigation vers Fruit Lens, Chatbot, Profil et Thèmes, plus menu latéral (profil, paramètres, logout).
- **ProfileDialog** : Choix avatar fichier ou badge (couleur, police, gras/italique, nombre de lettres), reset aux valeurs par défaut.
- **ThemeDialogs** : Sélection des couleurs par onglets (primary/background/buttons/icons) et bascule du mode sombre.
- **Fruit Lens** :
  - `fruit_screen_native.dart` (Android/iOS/desktop) avec `tflite_flutter`, `image_picker`, normalisation et top‑3 prédictions.
  - `fruit_screen_web.dart` (Web) avec `tflite_web` et initialisation CDN tfjs-tflite.
  - `fruit_screen.dart` choisit l’implémentation adaptée.
- **Chatbot** (`chat_screen.dart`) : UI markdown, streaming incrémental, contexte extrait de `assets/docs/brochure.pdf` via `ChatService` (RAG local). Requiert Ollama en local sur `http://localhost:11434` avec le modèle `gemma:2b`.

## Installation & configuration
### Prérequis
- Flutter SDK (≥ 3.9.2) et outils de build cibles (Android/iOS/Web/Desktop).
- Compte Firebase configuré (Google Services déjà référencés via `firebase_options.dart`).
- (Optionnel) Ollama pour le chatbot local : `ollama serve` puis `ollama pull gemma:2b`.

### Dépendances clés
- Firebase : `firebase_core`, `firebase_auth`
- Vision : `tflite_flutter` (native), `tflite_web` (web), `image_picker`, `image`
- Chat : `http`, `flutter_markdown`, `syncfusion_flutter_pdf`

### Étapes
1. Installer les dépendances :  
   `flutter pub get`
2. (Firebase) S’assurer que les fichiers Google services sont en place (Android/iOS) et que `firebase_options.dart` est généré (déjà présent).
3. (Chatbot) Lancer Ollama en local :  
   `ollama serve` puis `ollama pull gemma:2b`
4. Lancer l’app :  
   - Mobile/desktop : `flutter run`  
   - Web : `flutter run -d chrome`

## Guide d’utilisation
### Connexion / inscription
- Inscrivez-vous ou connectez-vous (Firebase). Après login, un dialogue demande le nom d’affichage.
![Écran de connexion](capture/Login.png)  
_Connexion_

![Saisie du nom](capture/Name.png)  
_Nom affiché après login_

![Inscription](capture/Register.png)  
_Formulaire d’inscription_

### Tableau de bord & navigation
- Accès rapide à Fruit Lens, Chatbot, Profil et Paramètres depuis la grille ou le drawer.
![Dashboard principal](capture/Dashboard 1.png)  
_Tableau de bord_

![Dashboard alternatif](capture/Dashboard 2.png)  
_Variations visuelles_

### Profil & Thème
- Ouvrir « Profile » pour choisir avatar ou badge (couleur, police, gras/italique, lettres).  
- Ouvrir « Settings » → « Theme Style » pour modifier primary/background/buttons/icons, ou « Dark Theme » pour le mode sombre.
![Profil – avatar](capture/Profile 1.png)  
_Profil avec avatar_

![Profil – badge](capture/Profile 2.png)  
_Profil en mode badge_

![Paramètres thème 1](capture/Setting 1.png)  
_Onglets de couleurs_

![Paramètres thème 2](capture/Setting 2.png)  
_Choix des couleurs_

![Paramètres thème 3](capture/Setting 3.png)  
_Mode sombre_

### Fruit Lens
- Choisir une image (galerie ou caméra). L’IA retourne le top‑3 des prédictions.  
- Sur Web, le chargement du modèle se fait via tfjs-tflite CDN.
![Fruit Lens](capture/Fruit.png)  
_Classification de fruits_

### Chatbot EMSI
- Posez vos questions sur l’EMSI ; les réponses sont issues de `assets/docs/brochure.pdf` via RAG local et modèle Ollama.
![Chatbot EMSI](capture/Chatbot.png)  
_Assistant EMSI_

## Notes de maintenance
- Les écrans hérités non utilisés (`login_page.dart`, `register_page.dart`, `home_page.dart`, `fruit_screen_stub.dart`) ont été supprimés pour réduire la dette.
- Le chatbot dépend d’un service local Ollama ; sans lui, une erreur d’accès sera affichée. Adapter `ChatService` si vous souhaitez pointer vers une API distante.
- Fruit Lens nécessite les assets `assets/models/fruit_model.tflite` et `assets/models/labels.txt` déclarés dans `pubspec.yaml`.

## Organisation des captures
Les captures sont stockées dans `capture/` et référencées via `![Description](capture/nom.png)` avec une légende en italique sous chaque image. Conservez ce schéma si vous ajoutez de nouvelles captures (nom explicite + section correspondante).
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
