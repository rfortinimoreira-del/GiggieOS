# GiggieOS (KiddieOS-like)

Sistema operacional simples em Assembly x86 16-bit, bootando via MBR, com bootloader, stage2, kernel, fonte 8x8, shell visual e drivers próprios.

## Estrutura
- `src/bootloader.asm`: MBR, mostra progresso, carrega stage2
- `src/stage2.asm`: carrega kernel
- `src/kernel.asm`: kernel (VGA, teclado, processos, shell)
- `src/font8x8.asm`: fonte 8x8
- `Makefile`: build e run

## Build
```bash
make
```

## Rodar (QEMU headless)
```bash
make run
```

## Próximos passos
- Implementar drivers, shell visual e comandos
- Inspirado no visual do KiddieOS (vide screenshot)
