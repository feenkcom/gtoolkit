Extension { #name : #ReIsValidInstanceVariableName }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
ReIsValidInstanceVariableName >> check [
	"The name is typed text, the reserved literals are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>

	| string |
	name isString ifFalse: [
		violator := name.
		^ false ].
	string := name asString.
	string isEmpty ifTrue: [
		violator := name.
		^ false ].
	(Symbol reservedLiterals includesSameContentAs: string) ifTrue: [
		violator := name.
		^ false ].
	string first isUppercase ifTrue: [
		violator := name.
		^ false ].
	(OCScanner isVariable: string) ifFalse: [
		violator := name.
		^ false ].
	^ true
]
