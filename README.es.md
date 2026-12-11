# DailyReals

[English](README.md)

![Lista por mazmorra](docs/screenshot-dungeons.png) ![Jefes de una mazmorra](docs/screenshot-bosses.png)

Addon para WoW Forever (cliente 1.60, Interface 16001). Lleva la cuenta de qué jefes de mazmorra ya te dieron hoy **Reales deslustrados de Minahonda** y cuáles te faltan. En español, inglés y portugués.

## Uso
- Icono del minimapa (también lo recogen los addons que agrupan iconos) o `/reales`: abre o cierra la ventana. `/reals` y `/dailyreals` funcionan en cualquier idioma.
- `/reales reset`: borra la lista de hoy. `/reales minimap`: muestra u oculta el icono del minimapa.
- Recordatorio de saqueo: si un jefe de la lista está muerto y no has cogido sus reales, una moneda pequeña arriba en la pantalla te lo recuerda (y su tooltip dice cuántos). Ve la muerte cuando el jefe es tu objetivo o está bajo el ratón. `/reales recordatorio` lo apaga.
- En la ventana: clic en un jefe para marcarlo o desmarcarlo a mano, clic en una mazmorra para plegarla y arrastra la esquina para cambiar el tamaño.

## Cómo detecta lo cobrado
Al saquear, mira de qué cadáver sale cada hueco. Si coges reales de un jefe de la lista, queda cobrado; si su botín no trae reales, queda "sin reales" (ya los cobraste hoy). Acierta aunque mueran varios jefes a la vez. No lee el registro de combate.

La lista se borra sola en el reinicio diario de misiones.
