Extension { #name : #ReAbstractTransformation }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
ReAbstractTransformation >> requestSelfArgumentName [
	^ ((self options at: #selfArgumentName) value: self)
		ifNotNil: [ :name | name asSymbol ]
]
