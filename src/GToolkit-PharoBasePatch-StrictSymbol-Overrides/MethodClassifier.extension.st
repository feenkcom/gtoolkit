Extension { #name : #MethodClassifier }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MethodClassifier >> protocolAccessorFor: aMethod [
	" If the method is a setter or getter for a  "
	"Symbol>>#allButLast answers a String, the instance variable names are Symbols: compare by content"
	<gtPharoPatch: #StrictComparison>
	| names selector |

	names := aMethod methodClass allInstVarNames.
	selector := aMethod selector.

	(selector endsWith: ':')
		ifTrue: [ "selector might be a setter"
			selector := selector allButLast ].

	(names includesSameContentAs: selector)
		ifFalse: [ ^ self ].
	protocol := 'accessing'
]
