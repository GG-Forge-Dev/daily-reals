# DailyReals

[English](README.md)

Addon para WoW Forever (cliente 1.60, Interface 16001). Lleva la cuenta de qué jefes de mazmorra ya te dieron hoy **Reales deslustrados de Minahonda** y cuáles te faltan. En español, inglés y portugués.

## Uso
- `/reales` (o `/reals`, `/reais`, `/dailyreals`): abre o cierra la ventana.
- `/reales reset`: borra la lista de hoy.
- Clic en un jefe de la ventana: lo marca o desmarca a mano.

## Cómo detecta lo cobrado
1. Al saquear, mira de qué cadáver sale cada montón de reales, así que acierta aunque mueran varios jefes a la vez.
2. Si los reales suben por otra vía y solo hay un jefe recién muerto, se los apunta a él.
3. Si un jefe muere y en 2 minutos no te ha dado reales, lo marca como "sin reales" (lo más probable es que ya los cobraras hoy).

La lista se borra sola en el reinicio diario de misiones. El registro de combate y el botín solo se escuchan dentro de mazmorras.
