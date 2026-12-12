abstract contract OwnablePermissions {
    function _requireCallerIsContractOwner() internal view virtual;
}