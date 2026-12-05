Extension { #name : #IceGitHubError }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
IceGitHubError >> messageText [
	"The JSON contents have String keys (STON fromString:)"
	<gtPharoPatch: #StrictComparison>
	^ self jsonContents at: 'message'
]
