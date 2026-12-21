# seller_website — KrishiDukaan Customer Storefront

Flutter web storefront for customers at ebskrishidukaan.com. Despite the folder name, this is the **customer** shop, not the seller app.

Customers browse categories, collections, brands and products, search, keep a cart and wishlist, check out, track orders and review products. The site is multilingual (English, Hindi, Marathi, Punjabi, Gujarati, Telugu, Tamil and more). It also has Be a Partner, Sell With Us and bulk enquiry forms. Customers sign in with phone OTP.

Checkout goes through **Fastrr (Shiprocket Checkout)**, launched from the cart and product pages (`lib/core/payment/fastrr_*`, `launchFastrrCheckout` in `web/index.html`). Marketing attribution (GA4, Meta) lives in `lib/core/tracking`.

## Configuration

| `--dart-define` | Purpose | Default |
|---|---|---|
| `API_BASE_URL` | Backend API base URL | Production Cloud Run API |
| `WS_BASE_URL` | Realtime WebSocket URL | Derived from the API URL |

The default points at **production**. For local work against a local backend, pass `--dart-define=API_BASE_URL=http://localhost:8080`.

## Development

```bash
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
```

## Production build and deploy

```bash
flutter build web --release
docker build -t seller-website .
```

The Docker image is nginx serving the prebuilt `build/web` folder with pre-gzipped assets (`nginx.conf`), listening on `$PORT` (8080) for Cloud Run. Run `flutter build web` before `docker build`.

## Related apps

- `ebs_biocrop_backend` — Spring Boot API
- `seller_hub` — EBS admin panel
- `seller_portal` — seller panel
