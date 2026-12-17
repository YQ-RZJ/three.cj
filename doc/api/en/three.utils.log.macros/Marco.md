# Marco
## macro LogAssist\(Tokens, Tokens\)
```cj
public macro LogAssist(attrTokens: Tokens, inputTokens: Tokens): Tokens
```
Conditional-compilation attribute macro for log-assist code

## macro LogDebug\(Tokens\)
```cj
public macro LogDebug(inputTokens: Tokens): Tokens
```
Emits a Debug-level log message

## macro LogError\(Tokens\)
```cj
public macro LogError(inputTokens: Tokens): Tokens
```
Emits an Error-level log message

## macro LogInfo\(Tokens\)
```cj
public macro LogInfo(inputTokens: Tokens): Tokens
```
Emits an Info-level log message

## macro LogLevelEnabled\(Tokens\)
```cj
public macro LogLevelEnabled(levelTokens: Tokens): Tokens
```
Compile-time constant macro: whether the given level is enabled

## macro LogTrace\(Tokens\)
```cj
public macro LogTrace(inputTokens: Tokens): Tokens
```
Emits a Trace-level log message

## macro LogWarnOnce\(Tokens\)
```cj
public macro LogWarnOnce(inputTokens: Tokens): Tokens
```
Emits a Warn-level log message only once

## macro LogWarn\(Tokens\)
```cj
public macro LogWarn(inputTokens: Tokens): Tokens
```
Emits a Warn-level log message

