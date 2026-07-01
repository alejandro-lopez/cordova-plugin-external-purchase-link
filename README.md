# cordova-plugin-external-purchase-link

Plugin Cordova para iOS que expone una API JavaScript sencilla para validar si la app puede realizar pagos, presentar el aviso nativo de StoreKit para compras externas y abrir enlaces externos de compra con las APIs nativas de iOS.

## Requisitos

- Cordova iOS 6.2.0 o superior.
- iOS con deployment target compatible con el proyecto principal. En este repositorio el `app/config.xml` usa iOS 13.0.
- Para abrir compras externas con StoreKit, el dispositivo debe ejecutar una versión de iOS compatible con `ExternalPurchase.canPresent` y `ExternalPurchase.presentNoticeSheet()`.
- La app debe tener los entitlements y metadatos de StoreKit External Purchase que correspondan a su storefront/región antes de mostrar enlaces externos de pago.

## Instalación local

Desde la raíz del repositorio, instala el plugin con:

```bash
cordova plugin add ./plugins/cordova-plugin-external-purchase-link
```

Si el flujo del proyecto versiona plugins locales en `app/config.xml`, declara el plugin con:

```xml
<plugin name="cordova-plugin-external-purchase-link" spec="../plugins/cordova-plugin-external-purchase-link" />
```

## Uso desde JavaScript

```js
window.ExternalPurchaseLink.open(
  "https://example.com/purchase",
  result => console.log("Opened", result.externalPurchaseToken),
  err => console.error(err)
);
```

También puedes verificar si el entorno iOS puede presentar compras externas:

```js
window.ExternalPurchaseLink.canOpen(
  canOpen => console.log("Can open:", canOpen),
  err => console.error(err)
);
```

## API

### `canOpen(success, error)`

Ejecuta el callback `success` con un booleano. Devuelve `true` solo cuando StoreKit permite pagos para el Apple ID/dispositivo actual y `ExternalPurchase.canPresent` indica que la app puede presentar compras externas en el storefront actual con sus entitlements vigentes.

### `open(url, success, error)`

Valida que `url` sea una cadena HTTP/HTTPS con host. Antes de abrirla, comprueba si la app puede realizar pagos con StoreKit (`AppStore.canMakePayments` en iOS 15+ y `SKPaymentQueue.canMakePayments()` en versiones anteriores), valida `ExternalPurchase.canPresent`, y presenta el aviso nativo con `ExternalPurchase.presentNoticeSheet()`.

Si la persona continúa desde el aviso, el plugin recibe `ExternalPurchase.NoticeResult.continuedWithExternalPurchaseToken(token:)`, agrega el token a la URL como query parameter `externalPurchaseToken` y abre la URL con `UIApplication.shared.open(...)`. El callback `success` recibe un objeto como:

```js
{
  opened: true,
  externalPurchaseToken: "..."
}
```

Si StoreKit no permite presentar compras externas, la persona cancela el aviso o la URL no puede abrirse, el plugin invoca el callback `error` con un mensaje descriptivo.
