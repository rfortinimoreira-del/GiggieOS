# GiggieOS — minimal educational x86 16-bit OS (assembly)

Este repositório contém um exemplo mínimo de sistema operacional escrito em Assembly x86 16-bit.

Conteúdo:
- `bootloader.asm` — bootloader MBR-like que carrega o kernel (setor 1 = bootloader, kernel a partir do setor 2)
- `kernel.asm` — kernel real-mode simples com shell em inglês e comandos básicos
- `Makefile`, `build.sh`, `run.sh` — scripts para montar a imagem e executar no QEMU

Requisitos:
- `nasm` (assembler)
- `dd` (normalmente presente em Linux)
- `qemu-system-i386` (para executar a imagem)

Como construir:

```bash
make
# ou
./build.sh
```

Como executar:

```bash
make run
# ou
./run.sh
```

Comandos disponíveis no shell (em inglês):
- `help` — lista comandos
- `ls` — lista arquivos embutidos (readme, license)
- `cat <file>` — mostra conteúdo (suporta `readme` e `license`)
- `echo <text>` — ecoa o texto
- `clear` — limpa a tela
- `reboot` — reinicia (BIOS bootstrap)
- `hello` — mensagem de saudação
- `about` — informações do sistema
 - `font` — switch to graphics and display a custom procedural font


Observações e limitações:
- Não há sistema de arquivos real — arquivos estão embutidos no binário do kernel.
- O kernel usa serviços BIOS (real mode). É um projeto educacional, não pronto para produção.

Divirta-se explorando e estendendo o GiggieOS!
# GiggieOS