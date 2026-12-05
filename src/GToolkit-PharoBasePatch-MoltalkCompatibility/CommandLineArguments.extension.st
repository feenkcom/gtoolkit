Extension { #name : #CommandLineArguments }

{ #category : #'*GToolkit-PharoBasePatch-MoltalkCompatibility' }
CommandLineArguments class >> current [
	^ MoltalkCompatibleCommandLineArguments current
]

{ #category : #'*GToolkit-PharoBasePatch-MoltalkCompatibility' }
CommandLineArguments >> hasFlag: aName [
	^ (arguments copyUpTo: '--') includes: '--' , aName asString
]
