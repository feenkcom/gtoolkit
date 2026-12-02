Extension { #name : #MCScriptDefinition }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCScriptDefinition class >> subclassForScriptSelector: selectorString [
	"The selector comes as a String from MCScriptParser (allButLast of the parsed keyword) and as a Symbol: compare by content"
	<gtPharoPatch: #StrictComparison>
	^self allSubclasses detect: [:ea | ea scriptSelector sameContentAs: selectorString]
]
