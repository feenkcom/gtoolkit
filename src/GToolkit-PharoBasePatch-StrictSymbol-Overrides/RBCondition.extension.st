Extension { #name : #RBCondition }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
RBCondition class >> checkInstanceVariableName: aName in: aClass [
	"The name is typed text, the reserved literals are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>

	| string |
	aName isString ifFalse: [ ^ false ].
	string := aName.
	string ifEmpty: [ ^ false ].
	(Symbol reservedLiterals includesSameContentAs: string) ifTrue: [ ^ false ].
	string first isUppercase ifTrue: [ ^ false ].
	^ OCScanner isVariable: string
]
