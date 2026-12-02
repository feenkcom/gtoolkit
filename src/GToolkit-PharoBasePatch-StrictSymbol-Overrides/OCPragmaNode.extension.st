Extension { #name : #OCPragmaNode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCPragmaNode >> defines: aName [
	"The error code name of <primitive: ... error: name> is a String literal, callers pass Symbols (whoDefines:): compare by content"
	<gtPharoPatch: #StrictComparison>
	^ self isPrimitive and: [ arguments anySatisfy: [ :each | each value sameContentAs: aName ] ]
]
