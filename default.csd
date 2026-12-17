<CsoundSynthesizer>
<CsOptions>
-n -d -+rtmidi=NULL -M0 -Q0
</CsOptions>
<CsInstruments>
sr = 44100
ksmps = 32
nchnls = 2
0dbfs = 1

massign 0, 1

instr 1
    kvol chnget "V"
    inote notnum
    ivel veloc 0, 1
    ifreq = cpsmidinn(inote)
    aenv madsr 0.01, 0.1, 0.7, 0.2
    asig vco2 ivel * 0.25, ifreq
    aout = asig * aenv * kvol
    outs aout, aout
endin

</CsInstruments>
<CsScore>
f 0 360000
</CsScore>
</CsoundSynthesizer>
