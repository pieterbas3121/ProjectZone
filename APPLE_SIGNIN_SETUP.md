# Apple Sign-In Setup voor ProjectZone

## Fout: Authorization failed: Error Domain=AKAuthenticationError Code=-7026

Deze fout betekent dat Apple Sign-In niet correct is geconfigureerd. Hier zijn de stappen om het op te lossen:

## Stap 1: Apple Sign-In Capability toevoegen

1. **Open je Xcode project**
2. **Selecteer je project** in de navigator
3. **Ga naar "Signing & Capabilities"**
4. **Klik op "+ Capability"**
5. **Zoek en voeg "Sign In with Apple" toe**

## Stap 2: Apple Developer Account configureren

1. **Ga naar Apple Developer Portal:** https://developer.apple.com/account
2. **Ga naar "Certificates, Identifiers & Profiles"**
3. **Selecteer "Identifiers"**
4. **Zoek je App ID** (DarkAlley.ProjectZone)
5. **Zorg dat "Sign In with Apple" is ingeschakeld**

## Stap 3: Provisioning Profile updaten

1. **Ga naar "Profiles" in Apple Developer Portal**
2. **Zoek je Development Profile**
3. **Klik "Edit"**
4. **Zorg dat "Sign In with Apple" capability is toegevoegd**
5. **Download en installeer het nieuwe profile**

## Stap 4: Xcode project opnieuw builden

1. **Clean Build Folder** (Cmd+Shift+K)
2. **Delete Derived Data** (Xcode > Preferences > Locations > Derived Data)
3. **Build opnieuw** (Cmd+B)

## Stap 5: Test op echte device

Apple Sign-In werkt alleen op echte devices, niet in de simulator.

## Alternatieve oplossing: Mock versie gebruiken

Als je problemen blijft houden, kun je de mock versie gebruiken die ik al heb gemaakt. Deze werkt zonder echte Apple Sign-In configuratie.

## Troubleshooting

- **Code=-7026:** Apple Sign-In capability niet geconfigureerd
- **Code=1000:** Provisioning profile mismatch
- **Simulator:** Apple Sign-In werkt niet in simulator

## Snelle test

Probeer eerst de mock versie te gebruiken om te testen of de rest van de app werkt, dan kun je later de echte Apple Sign-In configureren.

