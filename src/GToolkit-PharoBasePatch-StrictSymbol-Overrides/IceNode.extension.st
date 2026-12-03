Extension { #name : #IceNode }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceNode >> initialize [
	"The children are keyed by the names of packages, classes and methods (Symbols), and #resolve:ifPresent:ifAbsent: looks them up with
	the segments of a path (Strings, IceNode>>#path): look up the children by content, so that a merge finds the conflicting nodes"
	<gtPharoPatch: #StrictComparison>

	super initialize.
	childrenDictionary := GtStringContentDictionary new
]
