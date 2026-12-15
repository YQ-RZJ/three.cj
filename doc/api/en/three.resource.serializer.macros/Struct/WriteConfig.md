# Struct
## struct WriteConfig
```cj
struct WriteConfig
```


### prop dateTimeFormat: String
```cj
prop dateTimeFormat: String
```


### prop htmlSafe: Bool
```cj
prop htmlSafe: Bool
```


### prop indent: String
```cj
prop indent: String
```


### prop newline: String
```cj
prop newline: String
```


### prop useSpaceAfterSeparators: Bool
```cj
prop useSpaceAfterSeparators: Bool
```


### let compact
```cj
let compact: WriteConfig = WriteConfig(_newline: "", _indent: "", _usesSpaceAfterSeparators: false, _htmlSafe: false, _timeFormat: DateTimeFormat.RFC3339)
```


### let pretty
```cj
let pretty: WriteConfig = WriteConfig(_newline: "\n", _indent: "    ", _usesSpaceAfterSeparators: true, _htmlSafe: false, _timeFormat: DateTimeFormat.RFC3339)
```


