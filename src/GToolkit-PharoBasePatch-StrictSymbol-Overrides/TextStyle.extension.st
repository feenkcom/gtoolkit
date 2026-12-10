Extension { #name : #TextStyle }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
TextStyle class >> named: familyName [
	"Answer the TextStyle with the given name, or nil."
	"TextStyle named: 'NewYork'"
	"TextSharedInformation is keyed by Symbols, and by Strings (FontSet class>>#installAsTextStyle); LogicalFontManager>>#bestFontFor:whenFindingAlternativeIgnoreAll:
	passes the family names as Strings. Look the name up as given, then, with strict comparison, a String name as its Symbol"
	<gtPharoPatch: #StrictComparison>
	| textStyle |
	textStyle := TextSharedInformation at: familyName ifAbsent: [
		(Symbol strictComparison and: [ familyName isString and: [ familyName isSymbol not ] ])
			ifFalse: [ ^ nil ].
		TextSharedInformation at: familyName asSymbol ifAbsent: [ ^ nil ] ].
	(textStyle isKindOf: self) ifFalse: [ ^ nil ].
	^ textStyle
]
