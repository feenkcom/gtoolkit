Extension { #name : #OCSequenceNode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCSequenceNode >> defines: aName [
	"Variable names are Symbols (OCVariableNode>>#name:); callers pass Strings: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ temporaries anySatisfy: [ :each | each name sameContentAs: aName ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCSequenceNode >> removeTemporaryNamed: aName [
	"Variable names are Symbols (OCVariableNode>>#name:); callers pass Strings: compare by content"
	<gtPharoPatch: #StrictComparison>
	temporaries := temporaries reject: [ :each | each name sameContentAs: aName ]
]
