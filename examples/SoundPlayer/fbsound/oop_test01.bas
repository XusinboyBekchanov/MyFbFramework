#include "tests-common.bi"

#include once "mff/fbsound/fbsound_oop.bi"

'FBS_Set_PlugPath( FBSOUND_DLL_PATH )

' Sound.Play([nLoops])
' Samples.Length 

var Device  = SoundDevice()
var Samples = SampleBuffer("../data/jimi.mod")
var Sound   = SoundBuffer(Samples)
Sound.Play
print "play time: " & Samples.Length & " seconds"
print "press any key ..."
sleep
