# ShopPro Mobile

## API et suivi GPS

L'URL de l'API est configurable au build. Pour le téléphone Android physique
connecté en USB, l'application utilise par défaut `127.0.0.1:8001` sur le
téléphone. Redirigez ce port vers le port 8000 du PC avec ADB, puis démarrez
Laravel sur ce port depuis le dépôt API :

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb reverse tcp:8001 tcp:8000
php artisan serve --host=0.0.0.0 --port=8000
```

Pour un émulateur Android, utilisez la passerelle de l'émulateur et le port
8000 du PC :

```powershell
flutter run --dart-define=SHOPPRO_API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Pour un téléphone connecté au même réseau Wi-Fi sans redirection USB, utilisez
l'adresse IPv4 du PC et le port 8000 :

```powershell
flutter run --dart-define=SHOPPRO_API_BASE_URL=http://<ip-du-pc>:8000/api/v1
```

Le pare-feu du PC doit autoriser les connexions entrantes sur le port 8000.
Pour un pilote ou une production, utilisez l'URL HTTPS publique de l'API :

```powershell
flutter run --dart-define=SHOPPRO_API_BASE_URL=https://api.example.com/api/v1
```

Le détail de commande interroge le suivi toutes les 30 secondes pendant le
dernier kilomètre, y compris lorsqu'aucune position n'est encore disponible.
Les requêtes sont suspendues lorsque l'application passe en arrière-plan.
Le serveur peut ajuster cette cadence via
`DELIVERY_TRACKING_CUSTOMER_REFRESH_SECONDS`.

Pour préparer les données multi-vendeurs et GPS locales, lancez le seeder du
dépôt API depuis son dossier :

```powershell
php artisan db:seed --class=Database\Seeders\GpsMultiSellerDemoSeeder
```

Il crée une commande `GPS-MULTI-SELLER-DEMO-001`, trois vendeurs, six produits,
trois colis et une position fixe de démonstration. La carte l’identifie comme
une simulation ; le compte livreur doit démarrer le partage pour la remplacer
par une position GPS réelle. Ce seeder refuse de s’exécuter hors de
`APP_ENV=local`.

Le suivi n'affiche une position réelle que si un livreur authentifié et affecté
au colis publie ses coordonnées. Le rôle `delivery_driver` ouvre l’espace
livreur, où le conducteur démarre explicitement le partage. La permission
demandée est limitée à l’utilisation de l’application : il n’y a pas de
collecte en arrière-plan. En quittant l’application, le partage est suspendu
et l’application demande au serveur d’effacer la dernière position. Si le réseau
est indisponible, le serveur cesse de l’exposer à expiration du délai de
fraîcheur configuré.

Avant le pilote, déployer les migrations API, activer les rôles livreurs,
affecter des colis à des comptes actifs, puis vérifier les permissions GPS et
la précision de position sur les appareils réels. Utilisez exclusivement une
URL HTTPS et vérifiez les conditions d’usage des tuiles OpenStreetMap pour le
volume prévu.

## Préparation de production

Construisez chaque binaire de production avec l’URL HTTPS réelle de l’API :

```powershell
flutter build appbundle --release --dart-define=SHOPPRO_API_BASE_URL=https://<api-host>/api/v1
```

Le paiement électronique n’est pas encore intégré : le client accepte
uniquement le paiement à la livraison et ne doit pas afficher un paiement
comme réussi avant confirmation réelle de l’encaissement. Avant d’activer
Airtel Money, Orange Money ou la carte, intégrer un prestataire côté serveur,
vérifier les webhooks et ajouter les tests de rapprochement financier.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
