Class {
	#name : #GtStrictSymbolComparisonFlag,
	#superclass : #Object,
	#classInstVars : [
		'UseStrictComparison'
	],
	#category : #'GToolkit-PharoBasePatch-StrictSymbol-Flag'
}

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> clearIfRequestedByArguments: aCollectionOfStrings [

	(self isRequestedByArguments: aCollectionOfStrings)
		ifTrue: [ self clearStrictComparison ]
]

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> clearStrictComparison [

	^ UseStrictComparison := false
]

{ #category : #private }
GtStrictSymbolComparisonFlag class >> commandLineArguments [

	^ Smalltalk commandLine argumentsStartingAtIndex: 0
]

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> initialize [

	SessionManager default
		registerSystemClassNamed: self name
]

{ #category : #testing }
GtStrictSymbolComparisonFlag class >> isRequestedByArguments: aCollectionOfStrings [
	"Answer whether the command line arguments ask for strict comparison"

	^ aCollectionOfStrings includes: '--strictSymbolComparison'
]

{ #category : #testing }
GtStrictSymbolComparisonFlag class >> isStrictComparisonInstalled [
	"Answer whether GtStrictSymbolInstallation>>#enableStrictSymbolComparison installed strict comparison in the image:
	the Symbol tables compare by content and String>>#= looks at the flag"

	^ (Symbol classVarNamed: #SymbolTable) class == GtStringContentWeakSet
		and: [ (String >> #=) sendsSelector: #strictComparison ]
]

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> setStrictComparison [

	^ UseStrictComparison := true
]

{ #category : #testing }
GtStrictSymbolComparisonFlag class >> shouldUseStrictComparisonFor: aCollectionOfStrings [
	"Answer whether the image should compare strictly after starting with the command line arguments: they ask for it, and the
	image has strict comparison installed. With the original Symbol tables, strict comparison would break Symbol interning"

	^ (self isRequestedByArguments: aCollectionOfStrings)
		and: [ self isStrictComparisonInstalled ]
]

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> shutDown: quitting [
	"Clear the flag when the command line set it, so the saved image does not compare strictly in the startup
	handlers that run before #startUp: in the next session. A flag set by hand is kept"

	self clearIfRequestedByArguments: self commandLineArguments
]

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> startUp: resuming [
	"Set the strict comparison flag"

	"Any string comparisons made while processing the command line should not force strict comparison"
	UseStrictComparison := false.
	UseStrictComparison := self shouldUseStrictComparisonFor: self commandLineArguments
]

{ #category : #testing }
GtStrictSymbolComparisonFlag class >> useStrictComparison [

	^ UseStrictComparison ifNil: [ false]
]

{ #category : #initialization }
GtStrictSymbolComparisonFlag class >> useStrictComparison: aBoolean during: aBlock [
	"Evaluate aBlock with the strict comparison flag set to aBoolean, then restore the previous value"

	| aPreviousValue |
	aPreviousValue := UseStrictComparison.
	UseStrictComparison := aBoolean.
	^ aBlock ensure: [ UseStrictComparison := aPreviousValue ]
]
