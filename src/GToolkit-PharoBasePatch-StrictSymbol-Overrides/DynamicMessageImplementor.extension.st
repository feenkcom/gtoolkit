Extension { #name : #DynamicMessageImplementor }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
DynamicMessageImplementor >> isMessageASetter [
	"Symbol>>#allButLast answers a String, instance variable names are Symbols"
	<gtPharoPatch: #StrictComparison>

	^ message numArgs = 1 and: [ class instVarNames includes: message selector allButLast asSymbol ]
]
