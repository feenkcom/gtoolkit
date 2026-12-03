Extension { #name : #AbstractLayoutScope }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
AbstractLayoutScope >> resolveSlot: aName ifFound: foundBlock ifNone: exceptionBlock [
	"Slot names are Symbols; Object>>#instVarNamed: and #slotNamed: are often called with Strings: compare by content"
	<gtPharoPatch: #StrictComparison>
	self allSlotsDo: [ :slot |
		(slot name sameContentAs: aName) ifTrue: [ ^ foundBlock cull: slot ] ].
	^ exceptionBlock value
]
