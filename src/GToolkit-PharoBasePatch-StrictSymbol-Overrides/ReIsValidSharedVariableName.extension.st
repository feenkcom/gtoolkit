Extension { #name : #ReIsValidSharedVariableName }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
ReIsValidSharedVariableName >> check [
	"The name is typed text, the reserved literals are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>

	| string |
	name isString ifFalse: [
		violator := name.
		^ false ].
	string := name asString.
	(Symbol reservedLiterals includesSameContentAs: string) ifTrue: [
		violator := name.
		^ false ].
	string isEmpty ifTrue: [
		violator := name.
		^ false ].
	string first isUppercase ifFalse: [
		violator := name.
		^ false ].
	(OCScanner isVariable: string) ifFalse: [
		violator := name.
		^ false ].
	^ true
]
