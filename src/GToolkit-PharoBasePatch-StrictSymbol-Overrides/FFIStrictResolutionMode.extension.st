Extension { #name : #FFIStrictResolutionMode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
FFIStrictResolutionMode >> resolveUndeclaredTypeForArgument: aFFIValueArgument withResolver: aResolver [

	"Make strict all declarations except those using self and NULL.
	This is safe because:
	 - We can infer self from the current class
	 - the only implementor of prepareAsSelfFromCalloutDeclaration are those classes representing pointers
	 - NULL can only be of one specific type: void*
	 	 There is no ambiguity.
	NULL is a Symbol in literal-array signatures and a String in String signatures: compare by content.
	"
	<gtPharoPatch: #StrictComparison>

	(#(nil 'nil' 'NULL') includesSameContentAs: aFFIValueArgument value)
		 ifTrue: [ ^ (aResolver resolveType: #'void *') ].

	aFFIValueArgument value == #self ifTrue: [
		| externalType |
		externalType := aResolver requestor asExternalTypeOn: aResolver.
		^ externalType prepareAsSelfFromCalloutDeclaration ].

	"Otherwise, this is an untyped literal which is unsupported"
	aResolver unsupportedUntypedLiteral: aFFIValueArgument value
]
