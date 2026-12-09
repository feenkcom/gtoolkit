Extension { #name : #OCPatternBlockNode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCPatternBlockNode >> addArgumentWithNameBasedOn: aString to: aBlockNode [
	| name index vars |
	name := aString.
	vars := aBlockNode allDefinedVariables.
	index := 0.
	[ vars includesSameContentAs: name ]
		whileTrue: [ index := index + 1.
			name := name , index printString ].
	aBlockNode
		arguments: (aBlockNode arguments copyWith: (OCVariableNode named: name))
]
