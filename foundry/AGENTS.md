Use contracts/ as the shared boundary. Keep geometry generation deterministic and free of scene access on workers. Main thread owns rendering and physics. Use parcel-local metres and apply rise once.
