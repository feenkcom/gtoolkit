Extension { #name : #OCBlockNode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCBlockNode >> defines: aName [
	"Variable names are Symbols (OCVariableNode>>#name:); callers pass Strings: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ arguments anySatisfy: [ :each | each name sameContentAs: aName ]
]
