Extension { #name : #RBAbstractVariablesRefactoring }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
RBAbstractVariablesRefactoring >> processAssignmentNode: aNode [
	"Variable names are Symbols; ignore and classVariableNames are Strings (as in #processReferenceNode:)"
	<gtPharoPatch: #StrictComparison>
	| varName |
	varName := aNode variable name.
	(ignore sameContentAs: varName) ifTrue: [^self].
	(aNode whoDefines: varName) ifNotNil: [^self].
	(self instanceVariableNames includes: varName)
		ifTrue: [instVarWriters add: varName].
	(self classVariableNames includesSameContentAs: varName)
		ifTrue: [classVarWriters add: varName]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
RBAbstractVariablesRefactoring >> processReferenceNode: aNode [
	"Variable names are Symbols; ignore and classVariableNames are Strings"
	<gtPharoPatch: #StrictComparison>
	| varName |
	varName := aNode name.
	(ignore isString and: [ ignore asString = varName asString ]) ifTrue: [^self].
	(aNode whoDefines: varName) ifNotNil: [^self].
	(self instanceVariableNames includes: varName)
		ifTrue: [instVarReaders add: varName].
	(self classVariableNames includes: varName asString)
		ifTrue: [classVarReaders add: varName]
]
