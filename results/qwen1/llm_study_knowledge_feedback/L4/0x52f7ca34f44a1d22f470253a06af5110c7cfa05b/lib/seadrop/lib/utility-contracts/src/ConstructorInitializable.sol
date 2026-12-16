abstract contract ConstructorInitializable {
    modifier onlyConstructor() {
        _;
    }
}