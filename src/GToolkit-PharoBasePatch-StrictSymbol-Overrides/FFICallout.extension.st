Extension { #name : #FFICallout }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
FFICallout >> aliasForType: aTypeName [
	"TypeAliases has Symbol keys (built from a literal array); type names arrive as Strings (resolveType: trims them)"
	<gtPharoPatch: #StrictComparison>
	| alias |

	alias := aTypeName.
	(requestor isNotNil and: [ requestor respondsTo: #externalTypeAlias: ])
		ifTrue: [
			alias := requestor externalTypeAlias: aTypeName.
			alias ifNil: [ alias := aTypeName ] ].
	" internal aliases "
	^ TypeAliases at: alias asSymbol ifAbsent: [ alias ]
]

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
FFICallout >> loaderForArgNamed: argName [
	"Argument names are Symbols in literal-array signatures and Strings in String signatures"
	<gtPharoPatch: #StrictComparison>
	| loader |
	"try getting the argument from the method arguments"
	loader := self loaderFromMethodArgsNamed: argName.
	loader ifNil: [
		"special case, receiver argument"
		argName asString = 'self' ifTrue: [ loader := self receiverArgumentLoader ].
		loader ifNil: [
			"Ask the requestor for the argument"
			loader := requestor ffiInstVarArgument: argName generator: self.
			loader ifNil: [ | binding |
				binding := requestor ffiBindingOf: argName.
				binding ifNil: [ FFIVariableNameNotFound signalFor: argName].
				loader := FFIClassVariableArgument new
					argName: argName;
					yourself ] ] ].
	^ loader
]
