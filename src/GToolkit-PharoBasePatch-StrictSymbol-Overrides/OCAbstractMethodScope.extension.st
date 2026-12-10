Extension { #name : #OCAbstractMethodScope }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCAbstractMethodScope >> lookupLocalVar: aName [
	"Answer the variable of the method or block named aName, or nil"
	<gtPharoPatch: #StrictComparison>
	copiedVars at: aName ifPresent: [ :v | ^ v ].
	tempVector at: aName ifPresent: [ :v | ^ v ].
	tempVars at: aName ifPresent: [ :v | ^ v ].
	aName = self tempVectorName ifTrue: [ ^ self tempVectorVar ].
	^ nil
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCAbstractMethodScope >> lookupVar: name [
	"Variable names are Symbols, except the empty names of parse error nodes (Strings); callers such as Context>>#tempNamed: pass Strings.
	Look the name up as given, then a String name as its Symbol.
	The temp vector name is compared with =, so the method also works while tempVectorName is the original (a new String)"
	<gtPharoPatch: #StrictComparison>
	| aName |
	(self lookupLocalVar: name) ifNotNil: [ :v | ^ v ].
	aName := name isString ifTrue: [ name asSymbol ] ifFalse: [ name ].
	aName == name ifFalse: [ (self lookupLocalVar: aName) ifNotNil: [ :v | ^ v ] ].
	^ super lookupVar: aName
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCAbstractMethodScope >> tempVectorName [
	"the name of the tempVector is not a valid name of a temp variable
	 This way we avoid name clashes "
	"A Symbol, like the names of the other variables (OCVariableNode>>#name: uses asSymbol)"
	<gtPharoPatch: #StrictComparison>
	^ ('0vector', id asString) asSymbol
]
