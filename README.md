# RealesDiarios

Addon para WoW Forever (cliente 1.60, Interface 16001). Lleva la cuenta de qué jefes ya te dieron hoy **Reales deslustrados de Minahonda** y cuáles te faltan.

## Uso
- `/reales` o `/rd`: abre o cierra la ventana.
- `/reales reset`: borra la lista de hoy.
- Clic en un jefe de la ventana: lo marca o desmarca a mano.

## Cómo detecta lo cobrado
1. Al saquear, mira de qué cadáver sale cada hueco de reales. Así acierta aunque mueran varios jefes a la vez.
2. Si los reales suben por otra vía y solo hay un jefe recién muerto, se los apunta a él.
3. Si un jefe muere y en 2 minutos no te ha dado reales, lo marca como "sin reales".

La lista se borra sola en el reinicio diario de misiones. El registro de combate y el botín solo se escuchan dentro de mazmorras.
