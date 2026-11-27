# PetRadar — PetSafe Collar

Aplicativo Flutter (TCC) para acompanhar a coleira de um pet: localização em tempo real, identificação por QR Code, histórico de rotas, alertas e nível de bateria.

Tudo roda localmente no aparelho (`shared_preferences`); a única integração externa é a localização.

- **Página do app e download do APK:** https://medeirosdev.github.io/petradar/
- **Página do pet (destino do QR Code):** https://medeirosdev.github.io/petradar/pet/thor/

## Coleira

O código do ESP32 + GPS NEO-6M está em [`codigo_coleira/codigo.md`](codigo_coleira/codigo.md).
A coleira cria a rede Wi-Fi `PetSafe-Coleira` (senha `petsafe123`) e responde em
`http://192.168.4.1/localizacao`. O app consulta esse endereço a cada 3 s; sem
coleira, usa o GPS do celular.

### Na demonstração

1. Abra o app uma vez **com internet**: ele salva o mapa da região do pet no aparelho.
2. Conecte o celular na rede `PetSafe-Coleira` e mantenha os **dados móveis ligados**
   (se o Android avisar "Wi-Fi sem internet", escolha manter conectado).
   O app fala com a coleira pelo Wi-Fi e baixa o mapa pelos dados móveis.
3. Sem dados móveis, o mapa continua aparecendo com a parte já salva.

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
