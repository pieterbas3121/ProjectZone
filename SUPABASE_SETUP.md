# Supabase Setup voor ProjectZone

## Stap 1: Supabase Database Schema
1. Ga naar je Supabase dashboard: https://supabase.com/dashboard
2. Selecteer je project: `deapjsnuklpsiktnpckt`
3. Ga naar "SQL Editor"
4. Kopieer en plak de inhoud van `supabase_schema.sql` in de editor
5. Klik op "Run" om het schema aan te maken

## Stap 2: Apple Sign-In configureren
1. Ga naar "Authentication" > "Providers" in je Supabase dashboard
2. Schakel "Apple" provider in
3. Voer je Apple Developer Team ID in
4. Upload je Apple Sign-In certificaat

## Stap 3: Supabase Swift SDK toevoegen aan Xcode
1. Open je Xcode project
2. Ga naar "File" > "Add Package Dependencies..."
3. Voer deze URL in: `https://github.com/supabase/supabase-swift`
4. Selecteer de laatste versie en klik "Add Package"
5. Voeg de volgende targets toe aan je app:
   - `Supabase`
   - `SupabaseAuth`
   - `SupabaseStorage`

## Stap 4: Apple Sign-In configureren in Xcode
1. Selecteer je project in Xcode
2. Ga naar "Signing & Capabilities"
3. Klik op "+ Capability"
4. Voeg "Sign In with Apple" toe
5. Zorg dat je Apple Developer account is ingesteld

## Stap 5: Test de implementatie
1. Build en run je app
2. Je zou de authenticatie view moeten zien
3. Klik op "Sign in with Apple"
4. Volg de Apple Sign-In flow
5. Na succesvolle login zou je de project lijst moeten zien

## Troubleshooting
- Zorg dat je Apple Developer account is ingesteld
- Controleer dat je Team ID correct is in Supabase
- Zorg dat je certificaten zijn geüpload naar Supabase
- Controleer de console voor error berichten
