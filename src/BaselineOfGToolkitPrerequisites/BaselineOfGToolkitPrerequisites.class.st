Class {
	#name : #BaselineOfGToolkitPrerequisites,
	#superclass : #BaselineOf,
	#classVars : [
		'PostLoaded',
		'PreLoaded'
	],
	#category : #BaselineOfGToolkitPrerequisites
}

{ #category : #accessing }
BaselineOfGToolkitPrerequisites class >> apply: compileBlock toVersions: aCollection [ 

	(aCollection includes: SystemVersion current major) ifFalse: [ ^ self ].
	^ compileBlock value.
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites class >> apply: compileBlock toVersionsFrom: aNumber [

	(SystemVersion current major >= aNumber) ifFalse: [ ^ self ].
	^ compileBlock value.
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites class >> assertMethod: aCompiledMethod hasHash: aString [ 

	self assert: aCompiledMethod sha256HashString = aString
		description: [ 'Unexpected hash for: ', aCompiledMethod printString ].
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites class >> source: source withPatchPragma: aSymbol [
	"Answer the source code, ensuring that the supplied gtPharoPatch: pragma is present"
	| ast pragmaValue pragmaSource index |

	pragmaValue := aSymbol asSymbol.
	ast := RBParser parseMethod: source.
	ast pragmas 
		detect: [ :pragma | (pragma argumentAt: #gtPharoPatch:) value = pragmaValue ]
		ifFound: [ :pragma | ^ source ].
	pragmaSource := String streamContents: [ :stream |
		stream
			<< '<gtPharoPatch: #';
			<< aSymbol;
			<< '>';
			cr;
			tab ].
	index := ast body start.
	^ (source copyFrom: 1 to: index - 1),
		pragmaSource,
		(source copyFrom: index to: source size).
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchAuthor [
	self
		fastForPharo14: [ self compileMethodsForAuthor ]
		forPharo13: [ self compileMethodsForAuthor ]
		forPharo12: [  ]
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForAsClass [
	String 
		compile: 'asClass
	<gtPharoPatch: #Pharo12>
	"returns a global class with my name"
	^ self asClassInEnvironment: Smalltalk globals'
		classified: 'gt-pharo-patch'.
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForAstNodesInPharo12 [
	self 
		fastForPharo14: [ ]
		forPharo13:[ ]
		forPharo12: [
			RBNode withAllSubclasses do: [ :each | 
				(Object << ('OC', (each name withoutPrefix: 'RB'))asSymbol
					slots: {};
					package: 'GToolkit-Pharo12Stubs-AST') install ].
			RBNode allSubclasses do: [ :each | 
				('OC', (each name withoutPrefix: 'RB'))asSymbol asClass
					superclass: ('OC', (each superclass name withoutPrefix: 'RB'))asSymbol asClass ].
					
			#OCComment asClass rename: #OCCommentNode.
			
			(Object << #OCIRBuilder
					slots: {};
					package: 'GToolkit-Pharo12Stubs-AST') install.
			(Object << #OCParseTreeRewriter
					slots: {};
					package: 'GToolkit-Pharo12Stubs-AST') install.
					
			(Object << #OCIRInstruction
					slots: {};
					package: 'GToolkit-Pharo12Stubs-AST') install.
			(Object << #OCIRMethod
					slots: {};
					package: 'GToolkit-Pharo12Stubs-AST') install.
			(Object << #OCIRSequence
					slots: {};
					package: 'GToolkit-Pharo12Stubs-AST') install.
					
					
			(Object << #SystemEnvironment
					slots: {#cachedClassNames . #cachedNonClassNames. #cachedBehaviors};
					package: 'GToolkit-Pharo12Stubs-AST') install.
			
		]
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForBreakpoint [

	self 
		fastForPharo14: [] 
		forPharo13: [
			Breakpoint addSlot: #hitMutex ] 
		forPharo12: []
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForFT2Face [
	| source |

	source := 'newFaceFromExternalMemory: aFreeTypeExternalMemory index: anInteger
	| memSize holder returnCode retryCount |

	retryCount := 1.
	[ aFreeTypeExternalMemory validate.
	memSize := aFreeTypeExternalMemory bytes size.
	holder := PointerHolder new.

	FT2Library current checkLibrary.
	returnCode := FT2Library current
		              ffiNewFace: holder
		              fromMemory: aFreeTypeExternalMemory getHandle
		              size: memSize
		              index: anInteger.
	returnCode ~= 0 and: [ retryCount > 0 ] ] whileTrue:
		[ retryCount := retryCount - 1 ].
	returnCode ~= 0 ifTrue: [
		FT2Error
			errorCode: returnCode
			signal: ''Error reading new face from memory'' ].

	handle := holder value.
	self autoRelease'.
	
	self class assertMethod: FT2Face >> #newFaceFromExternalMemory:index:
		hasHash: 'd09db5da25526bf306c3e7f110aa73154225b866b25577e1f6253d935539e2d6'.
	FT2Face compile: (self class 
			source: source withPatchPragma: #Pharo11)
		classified: 'gt-pharo-patch' 
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForFinalizationProcess [
	self applyPatchForFinalizationProcessPharo12Plus 
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForFinalizationProcessPharo12Plus [

	(#FinalizationProcess asClassInEnvironment: Smalltalk globals)
		addClassVarNamed: 'MournLoopProcess';
		addClassVarNamed: 'StopRequested';
		addClassVarNamed: 'StoppedSemaphore';
		initialize.

	FinalizationProcess class compile:
'finalizationProcess
	"The finalization process arranges to send mourn to each element of the VM''s finalization queue,
	 which is accessed via primitiveFetchMourner.  The VM signals FinalizationSemaphore whenever
	 the queue is non-empty.  This process loops, waiting on the semaphore, fetches the first element
	 of the queue and then spawns a process at a higher priority to actually send the mourn messages.
	 If an error occurs in the higher priority mourn loop process then this process will simply spawn
	 another process, hence ensuring that errors in finalization methods don''t break finalization.

	 In addition this process also runs the old finalization scheme, supporting clients of the older,
	 WeakRegistry based scheme.  Hopefully this will go away when all clients have moved over."
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	| throttle firstMourner |

	throttle := Semaphore new.
	[ FinalizationSemaphore wait; initSignals.
	[ (firstMourner := self primitiveFetchMourner) notNil] whileTrue:
		[ MournLoopProcess := [
			[ [ self mournLoopWith: firstMourner]
				on: Error
				fork: [ :ex | ex pass ] ]
					ensure: [ throttle signal ].
			] forkAt: Processor activePriority + 1.
	 	throttle wait ] ] repeat'
		classified: 'gt-pharo-patch'.

	FinalizationProcess class compile:
'gtSummaryFor: aView
	<gtView>
	<gtClassView>
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	^ aView columnedList
		title: ''Summary'';
		priority: 10;
		items: [ {
			''FinalizationProcess'' -> TheFinalizationProcess.
			''FinalizationSemaphore'' -> FinalizationSemaphore size.
			''MournLoopProcess'' -> MournLoopProcess. } ];
		column: ''Item'' text: #key;
		column: ''Value'' text: #value;
		actionUpdateButton.'
		classified: 'gt-pharo-patch'.

	FinalizationProcess class compile:
'mournLoopWith: firstMourner
	"Send mourn to all the objects available in the mourn queue, starting
	 with firstMourner which the sender has already extracted for us.  If
	 an error occurs here, it will break this loop but the sender will spawn
	 another mournLoopWith: so that finalization is not broken by errors in
	 individual cases."
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	| mourner |
	mourner := firstMourner.
	[ [] ensure: [ mourner mourn ].
	 mourner := self primitiveFetchMourner.
	 mourner notNil ] whileTrue.
	MournLoopProcess := nil.'
		classified: 'gt-pharo-patch'.

	FinalizationProcess class compile:
'restartFinalizationProcess
	"kill any old process, just in case"
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	self stopFinalizationProcess.

	FinalizationSemaphore := Smalltalk specialObjectsArray at: 42.
	TheFinalizationProcess := [self finalizationProcess]
		forkAt: Processor userInterruptPriority.
	TheFinalizationProcess name: ''WeakArray Finalization Process'''
		classified: 'gt-pharo-patch'.

	FinalizationProcess class compile:
'stopFinalizationProcess
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	TheFinalizationProcess ifNotNil: 
		[TheFinalizationProcess terminate.
		TheFinalizationProcess := nil].

	MournLoopProcess ifNil: [ ^ self ].
	(MournLoopProcess isTerminated or: [ MournLoopProcess isTerminating ]) ifFalse:
		 [ MournLoopProcess terminate ].
	MournLoopProcess := nil.'
		classified: 'gt-pharo-patch'.

	FinalizationProcess class compile:
'shutDown: quitting
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	self stopFinalizationProcess'
		classified: 'gt-pharo-patch'.

	FinalizationProcess class compile:
'startUp: resuming
	<gtPharoPatch: #Pharo12>
	"DO NOT EDIT HERE, see BaselineOfGToolkitPrerequisites>>#applyPatchForFinalizationProcessPharo12Plus"
	self restartFinalizationProcess'
		classified: 'gt-pharo-patch'.
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForLeJsonV4Name [

	#(#FinalizationRegistryEntry #WeakKeyAssociation) do: [ :aClassName | 
		aClassName asClass classSide 
			compile: 'leJsonV4Name

	^ nil' classified: 'serialisation' ]
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForMethodAnnouncements [
	MethodModified addSlot: #cachedNewSourceCode.
	MethodModified addSlot: #cachedOldSourceCode.
	
	MethodAdded addSlot: #cachedNewSourceCode
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForPharo12StubsInPharo13 [
	self 
		fastForPharo14: [ ]
		forPharo13: [
			(Object << #Author
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
				
			(Object << #RBAbstractTransformation
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
			(Object << #RBRefactoring
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
			(Object << #RBTransformation
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
				
			(Object << #RBPullUpMethodRefactoring
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
			(Object << #RBPullUpInstanceVariableRefactoring
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
		] 
		forPharo12: []
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForPharo12StubsInPharo14 [
	self 
		fastForPharo14: [ 
			(Object << #Author
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
				
			(Object << #RBAbstractTransformation
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
			(Object << #RBRefactoring
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
			(Object << #RBTransformation
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
				
			(Object << #RBPullUpMethodRefactoring
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
			(Object << #RBPullUpInstanceVariableRefactoring
				slots: {};
				package: 'GToolkit-Pharo12Stubs') install.
		]
		forPharo13: [] 
		forPharo12: []
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForPharo13StubsInPharo12 [
	self 
		fastForPharo14: [ ]
		forPharo13: [ ]
		forPharo12: [
			(RBProgramNodeVisitor << #OCProgramNodeVisitor
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install.
				
			(RBRefactoring << #ReRefactoring
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install.
			(RBTransformation << #ReTransformation
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install.
			(RBAbstractTransformation << #ReAbstractTransformation
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install.
				
			(RBPullUpMethodRefactoring << #RePullUpMethodRefactoring
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install.
			(RBPullUpInstanceVariableRefactoring << #RePullUpInstanceVariableRefactoring
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install.
				
			(#ClapCommand asClass << #ClapCommandSpec
				slots: {};
				package: 'GToolkit-Pharo13Stubs') install ]
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForWinPlatform [
	WinPlatform
		compile: 'primGetEnvironmentVariable: lpName into: lpBuffer size: nSize
	<gtPharoPatch: #Pharo>
	"Primitive to obtain an environment variable using windows Wide Strings"
	"DO NOT EDIT: applied in BaselineOfGToolkitPrerequisites>>#applyPatchForWinPlatform"
	^ self ffiCall: #(ulong GetEnvironmentVariableW (Win32WideString lpName, Win32WideString  lpBuffer, ulong nSize))' 
		classified: 'gt-patch'.
		
	WinPlatform
		compile: 'getEnvironmentVariable: lpName into: lpBuffer size: nSize
	<gtPharoPatch: #Pharo>
	"Obtain an environment variable using windows Wide Strings"
	"DO NOT EDIT: applied in BaselineOfGToolkitPrerequisites>>#applyPatchForWinPlatform"
	| wasLpnamePinned wasLpBuffer |
	wasLpnamePinned := lpName isPinnedInMemory.
	wasLpBuffer := lpBuffer isPinnedInMemory.
	[
		^ self primGetEnvironmentVariable: lpName into: lpBuffer size: nSize] 
		
	ensure: [
		lpName getHandle setPinnedInMemory: wasLpnamePinned.
		lpBuffer getHandle setPinnedInMemory: wasLpBuffer.
	]' 
		classified: 'gt-patch'.
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchForWorkingSession [
	WorkingSession addSlot: #id  
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> applyPatchInlineMethodRefactoring [
	
	
	RBInlineMethodRefactoring addSlot: #inlineClass.
	RBInlineMethodRefactoring compile: 'inlineClass
	<gtPharoPatch: #Pharo11Pharo12>
			
	^ inlineClass
		ifNil: [ inlineClass := ( sourceMessage receiver name = ''super''
				ifTrue: [ class superclass ]
				ifFalse: [ class ] ) whoDefinesMethod: self inlineSelector
			]
		ifNotNil: [ inlineClass ]' classified: 'transforming'.
		
	RBInlineMethodFromComponentRefactoring  compile: 'inlineClass
	<gtPharoPatch: #Pharo11Pharo12>

	| imps |

	inlineClass ifNotNil: [ ^ inlineClass ].
	imps := ( self model allImplementorsOf: self inlineSelector ) asOrderedCollection.
	imps size = 1
		ifTrue: [ ^ inlineClass := imps first ].
	imps ifEmpty: [ self refactoringFailure: ''Nobody defines a method named '' , self inlineSelector ].
	inlineClass := self requestImplementorToInline: imps.
	inlineClass ifNil: [ self refactoringFailure: ''No implementor selected'' ].
	^ inlineClass' classified: 'transforming'. 
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> baseline: spec [
	<baseline>
	
	spec for: #common do: [ 
		spec preLoadDoIt: #preLoadGToolkitPrerequisites:.
		spec postLoadDoIt: #postLoadGToolkitPrerequisites:.
		spec
			package: 'GToolkit-PharoBasePatch-Deprecations';
			package: 'GToolkit-PharoBasePatch-SymbolTableSemaphore-Base';
			package: 'GToolkit-PharoBasePatch-SymbolTableSemaphore-Patch'
				with: [ spec requires: #('GToolkit-PharoBasePatch-SymbolTableSemaphore-Base') ] ;
			package: 'GToolkit-PharoBasePatch-Extensions';
			package: 'GToolkit-PharoBasePatch-Subscriptions' ;
			package: 'GToolkit-PharoBasePatch-Iceberg';
			package: 'GToolkit-PharoBasePatch-PharoIndex';
			package: 'GToolkit-PharoBasePatch-StrictSymbol';
			"Not loaded by default yet: the strict comparison overrides need the default-load analysis redone in a fresh GT first [feenkcom/gtoolkit#5273]
			package: 'GToolkit-PharoBasePatch-StrictSymbol-Overrides'
				with: [ spec requires: #('GToolkit-PharoBasePatch-StrictSymbol') ];"
			package: 'GToolkit-PharoBasePatch-ForPharo12';
			"Fixes and Pharo adjustments to help compatibility with Moltalk"
			package: 'GToolkit-PharoBasePatch-MoltalkCompatibility' ]
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> compileMethodsForAuthor [
	#Author asClass instanceSide
		compile: 'useAuthor: aString during: aBlock
	<gtPharoPatch: #Pharo13>
			
	^ aBlock value'
		classified: 'gt-patch'.

	^ #Author asClass classSide
		compile: 'useAuthor: aString during: aBlock
	<gtPharoPatch: #Pharo13>
			
	^ aBlock value'
		classified: 'gt-patch'
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> postLoadGToolkitPrerequisites: spec [
	(PostLoaded isNotNil and: [ PostLoaded ]) ifTrue: [ ^ self ].
	PostLoaded := true.

	self applyPatchForAsClass.
	self applyPatchForWorkingSession.
	self applyPatchForFinalizationProcess.
	self applyPatchForFT2Face.
	self applyPatchForLeJsonV4Name.
	self applyPatchInlineMethodRefactoring.
	self applyPatchForWinPlatform.
	self applyPatchForMethodAnnouncements.
	self applyPatchForBreakpoint.
	self applyPatchAuthor.
]

{ #category : #accessing }
BaselineOfGToolkitPrerequisites >> preLoadGToolkitPrerequisites: spec [
	(PreLoaded isNotNil and: [ PreLoaded ])
		ifTrue: [ ^ self ].
	PreLoaded := true. 
	
	self applyPatchForPharo13StubsInPharo12.
	self applyPatchForPharo12StubsInPharo13.
	self applyPatchForPharo12StubsInPharo14.
	
	self applyPatchForAstNodesInPharo12.
]
