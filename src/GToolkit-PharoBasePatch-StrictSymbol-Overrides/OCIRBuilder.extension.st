Extension { #name : #OCIRBuilder }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
OCIRBuilder >> addTemp: tempKey [
	"Temp names are Symbols (variable names); some generators (FFI) pass Strings: key the temp map by Symbols.
	Other keys (the decompiler uses Associations and OCIRRemoteArray objects) are kept as they are."
	<gtPharoPatch: #StrictComparison>
	| tempMap aKey |
	aKey := tempKey isString ifTrue: [ tempKey asSymbol ] ifFalse: [ tempKey ].
	tempMap := self currentScope tempMap.

	"adding the same var multiple times reuses the same offset"
	(tempMap includesKey: aKey) ifTrue: [ ^ 	self cacheIndex: aKey ].

	tempMap at: aKey put: tempMap size + 1.
	self cacheIndex: aKey
]
