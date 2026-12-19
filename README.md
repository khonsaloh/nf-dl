# nerdfonts.sh

Un script minimalista en **POSIX `sh`** para descargar, instalar, actualizar y gestionar tipografías de [Nerd Fonts](https://www.nerdfonts.com/) en Linux desde la terminal utilizando `fzf`.

## Características

* **Ultraligero y POSIX puro (`#!/bin/sh`):** Sin dependencias pesadas ni sintaxis específica de Bash.
* **Selección múltiple con `fzf`:** Busca por nombre, consulta el tamaño de cada archivo antes de descargar y marca varias fuentes a la vez (`Tab` para marcar individualmente, `Ctrl+A` para seleccionar/deseleccionar todas).
* **Instalación directa por parámetro (`-i`):** Ideal para automatizar configuraciones o *dotfiles* sin abrir el menú interactivo.
* **Actualizaciones inteligentes (`-U`):** Guarda el tag de versión instalado en cada carpeta (`.version`) para descargar únicamente las fuentes que tengan una nueva versión en GitHub.
* **Gestión limpia:** Instala cada fuente en su propia subcarpeta (`~/.local/share/fonts/<Fuente>`), facilitando listarlas (`-l`) o desinstalarlas (`-u`) sin tocar el resto de tipografías del sistema.
* **Soporte global (`-s`):** Permite instalar y gestionar fuentes para todos los usuarios en `/usr/share/fonts` usando `sudo`.

---

## Dependencias

Asegúrate de tener instaladas las siguientes herramientas estándar en tu sistema:

* `curl`
* `jq`
* `fzf` (necesario para los menús interactivos de instalación y desinstalación)
* `unzip`
* `fontconfig` (`fc-cache` y `fc-list`)
* `coreutils` (`numfmt`)

---

## Instalación

1. Descarga el script y dale permisos de ejecución:
   ```sh
   chmod +x nerdfonts.sh
   ```

2. Muévelo a un directorio incluido en tu `$PATH` (por ejemplo, `~/.local/bin`):
   ```sh
   mkdir -p ~/.local/bin
   mv nerdfonts.sh ~/.local/bin/nerdfonts
   ```

---

## Uso

```sh
nerdfonts [opciones]
```

### Opciones disponibles

| Opción | Descripción |
| :--- | :--- |
| *(sin opciones)* | Abre el menú interactivo de `fzf` para buscar e instalar fuentes. |
| `-i <fuentes>` | Instala directamente las fuentes indicadas separadas por coma (ej. `JetBrainsMono,FiraCode`). |
| `-s` | Aplica la acción a nivel de sistema en `/usr/share/fonts` (requiere `sudo`). |
| `-u` | Abre `fzf` para seleccionar y desinstalar fuentes instaladas. |
| `-U` | Comprueba la última versión en GitHub y actualiza solo las fuentes desactualizadas. |
| `-l` | Lista todas las Nerd Fonts instaladas junto con su versión actual. |
| `-h` | Muestra el mensaje de ayuda. |

### Ejemplos

* **Elegir varias fuentes de forma interactiva:**
  ```sh
  nerdfonts
  ```
* **Instalar directamente dos fuentes sin menú:**
  ```sh
  nerdfonts -i JetBrainsMono,Hack
  ```
* **Instalar una fuente para todo el sistema:**
  ```sh
  sudo nerdfonts -s -i FiraCode
  ```
* **Actualizar todas las fuentes instaladas:**
  ```sh
  nerdfonts -U
  ```

---

## Autocompletado (Opcional)

* **Bash** (añadir a `~/.bashrc`):
  ```bash
  complete -W "-i -s -u -U -l -h" nerdfonts
  ```

* **Zsh** (guardar como `_nerdfonts` en tu carpeta de funciones `fpath`):
  ```zsh
  #compdef nerdfonts

  _arguments \
    '-i[Instalar fuentes directamente separadas por coma]:fuentes:' \
    '-s[Instalar o gestionar fuentes a nivel de sistema]' \
    '-u[Desinstalar fuentes seleccionadas con fzf]' \
    '-U[Actualizar Nerd Fonts con nueva versión]' \
    '-l[Listar Nerd Fonts instaladas]' \
    '-h[Mostrar ayuda]'
  ```

---


