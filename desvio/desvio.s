; Desvio gravado na area vazia do menu original v4 (bloco 1, banco 12, $8B7E): abre o PCE-PLUS do bloco 2 ao ligar.
; Entra por $AB78 (banco 11): "jmp $AB7E" vira "jmp $8B7E" trocando so um byte (AB -> 8B). Chega aqui com o banco 12 em $8000,
; registradores abertos, $E007=1, e com o controle ja lido pelo menu original: $2228 = lados e botoes (bit 0 I, 1 II, 2 SELECT, 3 RUN).
; $2693 nao serve: com o controle de 6 botoes vale $50 sem nada apertado.
; Interruptor: "cpy $AB7E" (CC 7E AB) nao faz nada; trocar so um bit (CC -> 4C) faz dele "jmp $AB7E", o menu original.
	.bank 0
	.org $4b7e
desvio:	cpy $ab7e
	lda $2228
	and #$0f
	bne volta
	lda #$21		; janela no bloco 2, sem mudar o que roda
	sta $e007
	tma #3
	pha
	lda #$40
	tam #3
	ldy $7fff		; ultimo byte gravado do PCE-PLUS
	ldx #7
.l:	lda $6000,x
	cmp nome+$4000,x
	bne .f
	dex
	bpl .l
.f:	pla
	tam #3
	inx			; 0: o nome confere
	bne volta0
	iny			; 0: gravacao incompleta
	beq volta0
	sei
	tii rotina+$4000,$3f00,volta0-rotina
	jmp $3f00
rotina:	lda #$02		; como o menu original passa do bloco 0 para o 1
	sta $e007
	sta $e006
	stz $e005
	jmp [$fffe]
volta0:	lda #$01
	sta $e007
volta:	jmp $ab7e
nome:	db "PCE-PLUS"
fim:
