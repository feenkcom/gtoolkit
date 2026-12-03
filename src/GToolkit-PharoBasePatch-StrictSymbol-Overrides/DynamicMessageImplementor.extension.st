Extension { #name : #DynamicMessageImplementor }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
DynamicMessageImplementor >> isMessageASetter [
	"Symbol>>#allButLast answers a String, instance variable names are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ message numArgs = 1 and: [ class instVarNames includesSameContentAs: message selector allButLast ]
]
