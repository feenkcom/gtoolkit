Extension { #name : #WorkingSession }

{ #category : #'*GToolkit-PharoBasePatch-MoltalkCompatibility' }
WorkingSession >> isInteractive [
	^ Smalltalk image isHeadless not
		or: [ CommandLineArguments current hasFlag: #interactive ]
]
