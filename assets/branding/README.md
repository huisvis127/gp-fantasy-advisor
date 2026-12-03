# Polewise car — icono C

`polewise-car-icon-source.png` es el original generado a partir de la propuesta
`icono-prueba-m-v2.png` de la entrega Polewise Moto indicada por el titular.
Se sustituyó la M por una C y el texto por POLEWISE CAR. La referencia de Moto
no se modificó.

`tools/prepare_car_icon.py` adapta ese original a los recursos Android. Los PNG
conservan la imagen y su proporción; el icono adaptativo usa una C vectorial
angular con gradiente dentro del área segura de Android, y la versión temática
usa la misma silueta en blanco. En estas variantes pequeñas no se incluye el
texto inferior, para mantener la C legible bajo las máscaras del lanzador.

Después de cambiar el original, ejecutar ese script y
`tools/generate_play_assets.py`, comprobar los recursos y recompilar la APK/AAB.
