Extension { #name : #RBAddParameterRefactoring }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
RBAddParameterRefactoring >> safeVariableNameFor: aClass temporaries: allTempVars [
	"The temporary names are Symbols, the generated names Strings (as RBAddParameterTransformation): compare by content"
	<gtPharoPatch: #StrictComparison>
	| baseString index newString |
	newString := baseString := 'anObject'.
	index := 0.

	[(allTempVars includesSameContentAs: newString)
		or: [aClass definesInstanceVariable: newString]]
			whileTrue:
				[index := index + 1.
				newString := baseString , index printString].
	^newString
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
RBAddParameterRefactoring >> safeVariableNamed: argName for: aClass temporaries: allTempVars [
	"The temporary names are Symbols, the generated names Strings (as RBAddParameterTransformation): compare by content"
	<gtPharoPatch: #StrictComparison>
	| baseString index newString |
	((allTempVars includesSameContentAs: argName)
		or: [aClass definesInstanceVariable: argName]) ifFalse: [ ^ argName ].
	newString := baseString := 'anObject'.
	index := 0.

	[(allTempVars includesSameContentAs: newString)
		or: [aClass definesInstanceVariable: newString]]
			whileTrue:
				[index := index + 1.
				newString := baseString , index printString].
	^newString
]
