pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Usage:
// Command.exec(["command", "--flag"]).then(callback);
Singleton {
    id: root

    function exec(command) {
        return new Promise((resolve, reject) => {
            const proc = factory.createObject(root, {
                command,
                resolve,
                reject
            });
            proc.running = true;
        });
    }

    Component {
        id: factory

        Process {
            required property var resolve
            required property var reject

            stdout: StdioCollector {
                id: output
            }

            onExited: code => {
                if (code === 0)
                    resolve(output.text.trim());
                else
                    reject(new Error(`Exit code: ${code}`));

                destroy();
            }
        }
    }
}
