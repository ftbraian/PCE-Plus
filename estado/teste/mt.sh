source ../mm.sh; cd $S/ss; J=$(find $B/original -name 'R-Type (J).pce' | head -1)
rm -f te.pce; python3 aplicat.py $B && python3 mt/menu/montar.py $T/pceas $B/teste-leitura/font8x8_basic.h te.pce > te.log; [ -s te.pce ] || { grep -B1 rror te.log; echo NAO MONTOU; return 1; }; tail -1 te.log | cut -c1-20; grep -iB1 rror te.log | head -4; python3 $T/flash.py $T/tos.pce flt.bin te.pce
python3 $B/estado/gerar.py $T/pceas $S/es/sime flt.bin "$J" ESTADO.DAT SALVO.DAT | cut -c1-60
