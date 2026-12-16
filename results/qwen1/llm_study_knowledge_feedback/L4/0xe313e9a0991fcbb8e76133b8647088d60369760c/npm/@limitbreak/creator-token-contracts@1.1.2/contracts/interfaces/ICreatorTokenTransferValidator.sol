interface IEOARegistry {}

interface ITransferSecurityRegistry {}

interface ITransferValidator {}

interface ICreatorTokenTransferValidator is ITransferSecurityRegistry, ITransferValidator, IEOARegistry {}