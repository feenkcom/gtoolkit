Extension { #name : #OCParseTreeSearcher }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCParseTreeSearcher >> variableNamed: aString [
	"The context is keyed by pattern variable nodes, whose names are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ (context associations detect: [ :assoc | assoc key name sameContentAs: aString ]) value
]
