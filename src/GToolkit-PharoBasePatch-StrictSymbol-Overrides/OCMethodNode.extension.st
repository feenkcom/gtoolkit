Extension { #name : #OCMethodNode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCMethodNode >> defines: aName [
	"Variable names are Symbols (OCVariableNode>>#name:); callers pass Strings: compare by content"
	<gtPharoPatch: #StrictComparison>
	^ (arguments anySatisfy: [ :each | each name sameContentAs: aName ])
		or: [ self pragmas anySatisfy: [ :pragma | pragma defines: aName ] ]
]
