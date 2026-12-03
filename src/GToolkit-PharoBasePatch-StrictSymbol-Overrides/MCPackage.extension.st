Extension { #name : #MCPackage }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCPackage >> = other [
	"MCPackage names are Strings or Symbols (MCPackage named: aPackage name); hash already ignores the kind: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ other species = self species and: [ other name sameContentAs: name ]
]
