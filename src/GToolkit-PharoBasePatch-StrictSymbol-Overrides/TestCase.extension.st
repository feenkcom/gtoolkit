Extension { #name : #TestCase }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
TestCase >> cleanUpInstanceVariables [
	"instanceVariablesToKeep answers Strings (#('testSelector'), also in the subclasses); instance variable names are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>
	self class allInstVarNames do: [ :name |
		(self instanceVariablesToKeep includesSameContentAs: name) ifFalse: [
			self instVarNamed: name put: nil ] ]
]
