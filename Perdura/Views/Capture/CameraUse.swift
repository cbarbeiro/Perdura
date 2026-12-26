/// What the form opens the camera for.
enum CameraUse: Identifiable {
    case code
    case document

    var id: Self { self }
}
