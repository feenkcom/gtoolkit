Extension { #name : #MetacelloMemberListSpec }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MetacelloMemberListSpec >> map [
	"Baselines name packages and groups with Strings and with Symbols: key the members by content, a String and a Symbol
	with the same characters are the same name (the keys keep their kinds)"
	<gtPharoPatch: #StrictComparison>
	| map |
	memberMap ifNotNil: [ ^ memberMap ].
	map := GtStringContentDictionary new.
	self list do: [ :member |
		member
			applyAdd: [ :memberSpec | self mapAdd: memberSpec into: map ]
			copy: [ :memberSpec | self mapCopy: memberSpec into: map ]
			merge: [ :memberSpec | self mapMerge: memberSpec into: map ]
			remove: [ :memberSpec | self mapRemove: memberSpec into: map ] ].
	memberMap := map.
	^ memberMap
]
