Extension { #name : #Behavior }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
Behavior >> whichClassDefinesInstVar: aString [
	"Instance variable names are Symbols; callers pass Strings (RBVariableEnvironment class>>#on:referencesToInstanceVariable:in:): compare by content"
	<reflection: 'Class structural inspection - Instance variable inspection'>
	<gtPharoPatch: #StrictComparison>
	^ self whichSuperclassSatisfies: [ :aClass | aClass instVarNames includesSameContentAs: aString ]
]
