Extension { #name : #FFIInferenceResolutionMode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
FFIInferenceResolutionMode >> resolveUndeclaredTypeForArgument: aFFIValueArgument withResolver: aResolver [
	"Constant values are Symbols in literal-array signatures (NULL, nil) or Strings when quoted ('NULL'): compare nil and NULL by content.
	Only the Symbol #self means the receiver, as in FFIConstantArgument>>#resolveUsing:"
	<gtPharoPatch: #StrictComparison>
	| aValue |
	aValue := aFFIValueArgument value.
	(#(nil 'nil' 'NULL') includesSameContentAs: aValue)
		ifTrue: [ ^ (aResolver resolveType: #'void *') ].
	(#(true false) includes: aValue)
		ifTrue: [ ^ aResolver resolveType: #bool ].
	aValue isInteger
		ifTrue: [ ^ (aValue >=0
			ifTrue: [ aResolver resolveType: #uint32 ]
			ifFalse: [ aResolver resolveType: #int32 ]) ].
	aValue == #self ifTrue: [
		^ (aResolver requestor asExternalTypeOn: aResolver)
			prepareAsSelfFromCalloutDeclaration ].

	^ aValue isSymbol
		ifTrue: [
			"This is actually a class variable with a value..."
			aResolver resolveType: aValue ]
		ifFalse: [ aResolver unsupportedUntypedLiteral: aValue ]
]
