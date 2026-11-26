# PetRadar — PetSafe Collar

Aplicativo Flutter (TCC) para acompanhar a coleira de um pet: localização em tempo real, identificação por QR Code, histórico de rotas, alertas e nível de bateria.

Tudo roda localmente no aparelho (`shared_preferences`); a única integração externa é a localização.

- **Página do app e download do APK:** https://medeirosdev.github.io/petradar/
- **Página do pet (destino do QR Code):** https://medeirosdev.github.io/petradar/pet/thor/

## Rodando

```bash
flutter pub get
flutter run
```

Gerar o APK:

```bash
flutter build apk --release
```

## Branches

- `main` — código do aplicativo
- `gh-pages` — página do aplicativo, APK e página pública do pet
