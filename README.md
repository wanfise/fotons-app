# Fótons App (base)

Base única em Flutter para Android, iOS, iPad, tablets, Windows e Mac. Serve para conferir se o app abre, se chama a plataforma da Fótons e se a tela se adapta a cada aparelho.

## O que tem
- **Diagnóstico:** chama os endereços públicos da plataforma, do CRM e do serviço de vídeo e mostra verde, amarelo ou vermelho, com código HTTP e tempo de resposta. Botão para copiar o relatório.
- **Aparelho:** plataforma, tipo de tela (celular, tablet, computador), tamanho, orientação.
- **Animação:** teste de animação 2D (anel de luz e brilhos). É o lugar onde o Rive entra depois.
- **Config:** troca do endereço base (padrão: produção pública).

O sandbox é protegido por chave de acesso, então responde 403 para o app. Isso é esperado.

## Baixar os apps prontos
1. Abra a aba **Actions** do repositório e clique em **Compilar apps Fótons**.
2. Clique em **Run workflow** (ou veja a última execução verde).
3. No fim da execução, baixe em **Artifacts**:
   - `fotons-android-apk`: instale o `.apk` no Android e em tablets Android.
   - `fotons-windows`: descompacte e abra `fotons_app.exe`.
   - `fotons-mac`: descompacte, clique com o botão direito no app e escolha Abrir (não tem assinatura da Apple).
   - `fotons-ios-ipad`: `.ipa` sem assinatura. Para instalar no iPhone e no iPad use Sideloadly ou AltStore com seu Apple ID, ou assine com uma conta Apple Developer.

## Rodar no seu computador (com Flutter instalado)
```
flutter create --project-name fotons_app --org br.com.fotonsstudios --platforms=android,ios,macos,windows .
flutter pub get
flutter run
```
As pastas de cada plataforma são geradas pelo `flutter create`. No Android acrescente a permissão `INTERNET` no `AndroidManifest.xml` principal e, no Mac, a permissão `com.apple.security.network.client` nos arquivos `.entitlements` (o workflow já faz isso).
