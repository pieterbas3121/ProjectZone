# ProjectZone App Cache Wissen

## Probleem
De app onthoudt je Apple Sign-In status en probeert automatisch in te loggen met het verkeerde Apple account.

## Oplossing: App Cache Wissen

### Methode 1: App Data Wissen via Finder

1. **Open Finder**
2. **Ga naar `~/Library/Containers/`**
3. **Zoek de map `DarkAlley.ProjectZone`**
4. **Verwijder de hele map** (of alleen de cache submap)
5. **Herstart de app**

### Methode 2: Via Terminal (Sneller)

```bash
# Ga naar de app container
cd ~/Library/Containers/DarkAlley.ProjectZone

# Bekijk wat er in zit
ls -la

# Verwijder cache en preferences
rm -rf Data/Library/Caches/*
rm -rf Data/Library/Preferences/*

# Of verwijder alles (meer drastisch)
rm -rf Data/*
```

### Methode 3: App Reset via Xcode

1. **Open Xcode**
2. **Run je app**
3. **Ga naar Product > Clean Build Folder**
4. **Stop de app**
5. **Run opnieuw**

### Methode 4: App Reinstalleren

1. **Verwijder ProjectZone** uit Applications
2. **Verwijder de container** uit `~/Library/Containers/`
3. **Build en installeer opnieuw** via Xcode

## Specifieke ProjectZone Cache Locaties

```
~/Library/Containers/DarkAlley.ProjectZone/
├── Data/Library/Caches/          # App cache
├── Data/Library/Preferences/     # User preferences
├── Data/Library/Application Support/  # App data
└── Data/Library/Keychains/       # Keychain data
```

## Apple Sign-In Cache Wissen

Voor Apple Sign-In specifiek:

```bash
# Apple Sign-In cache
rm -rf ~/Library/Containers/DarkAlley.ProjectZone/Data/Library/Keychains/*

# Of via Keychain Access app
# Open Keychain Access > Login > All Items
# Zoek naar "ProjectZone" of "Apple ID"
# Verwijder relevante entries
```

## Test na Cache Wissen

1. **Start de app opnieuw**
2. **Je zou het authenticatie scherm moeten zien**
3. **Apple Sign-In zou moeten vragen om account selectie**

## Troubleshooting

- **App start niet:** Container volledig verwijderen
- **Nog steeds ingelogd:** Keychain entries verwijderen
- **Apple Sign-In problemen:** Apple ID uitloggen in System Preferences

