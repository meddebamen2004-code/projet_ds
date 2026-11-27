
# DEVMOB-ServiceBooking

Application Flutter de réservation de services (coiffure, réparation, cours),
avec un espace client et un espace professionnel.

## Fonctionnalités réalisées
- Connexion avec redirection selon le rôle (client / pro)
- Création de compte, mot de passe oublié (code de réinitialisation)
- Captcha maison (sans Google reCAPTCHA)
- Option « Rester connecté » (session chiffrée)

## Technologies
Flutter, Provider, SQLite (sqflite), flutter_secure_storage

## Structure
lib/models, lib/services, lib/providers, lib/views/client, lib/views/pro, lib/widgets

## Maquette
Figma : [COLLEZ_VOTRE_LIEN_ICI](https://www.figma.com/design/AzdW381ymAJboxUcsawe7D/DEVMOB-ServiceBooking?node-id=32-646&t=XaeewxpPKAfEHqbS-1)

## Comptes de test
client@demo.com / 123456
pro@demo.com / 123456

## Lancer
flutter pub get
flutter run