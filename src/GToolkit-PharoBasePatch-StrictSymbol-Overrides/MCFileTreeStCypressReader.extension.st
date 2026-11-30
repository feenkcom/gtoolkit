Extension { #name : #MCFileTreeStCypressReader }

{ #category : #'*GToolkit-PharoBasePatch-StrictSymbol-Overrides' }
MCFileTreeStCypressReader >> setPackageTagIn: definition fromCategory: category [
	"The category comes from properties.json as a String, the package name is a Symbol: compare them by content"
	<gtPharoPatch: #StrictComparison>
	| packageName |
	packageName := definition packageName.
	(self verifyCategory: category matches: packageName) ifFalse: [
		self error: 'Class category name ' , category , ' for the class ' , definition name , ' is inconsistent with the package name ' , packageName ].

	"If the category is the package name then it means that there is not tag"
	(category sameContentAs: packageName) ifFalse: [ definition tagName: (category withoutPrefix: packageName , '-') ]
]
